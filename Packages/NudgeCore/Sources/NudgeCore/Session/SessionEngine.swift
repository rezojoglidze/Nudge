import Foundation
import Observation
import os

public enum PreviewResult: Equatable, Sendable {
    case moved
    case permissionRequired
    case interrupted
    case unavailable
    case busy
}

/// Runs sessions: owns the state machine, schedules work on a monotonic clock, moves the pointer,
/// holds power assertions, and reacts to idle, lock, battery, wake, and permission changes.
///
/// Scheduling uses one task at a time that sleeps until the next deadline. Every state change cancels it
/// and computes a fresh deadline, so timers are never duplicated and nothing polls while idle.
@MainActor
@Observable
public final class SessionEngine {
    public struct Dependencies {
        public let clock: any SessionClock
        public let cursor: any CursorControlling
        public let activityMonitor: any UserActivityMonitoring
        public let permissions: any AccessibilityPermissionProviding
        public let sleepPreventer: any SleepPreventing
        public let powerMonitor: any PowerSourceMonitoring
        public let systemEvents: any SystemEventMonitoring
        public let notifier: any SessionNotifying

        public init(
            clock: any SessionClock,
            cursor: any CursorControlling,
            activityMonitor: any UserActivityMonitoring,
            permissions: any AccessibilityPermissionProviding,
            sleepPreventer: any SleepPreventing,
            powerMonitor: any PowerSourceMonitoring,
            systemEvents: any SystemEventMonitoring,
            notifier: any SessionNotifying
        ) {
            self.clock = clock
            self.cursor = cursor
            self.activityMonitor = activityMonitor
            self.permissions = permissions
            self.sleepPreventer = sleepPreventer
            self.powerMonitor = powerMonitor
            self.systemEvents = systemEvents
            self.notifier = notifier
        }
    }

    static let permissionPollInterval: Duration = .seconds(2)

    public private(set) var machine = SessionStateMachine()
    public private(set) var isMoving = false

    /// Called when a session starts or ends and when it needs access. Set once by the composition root.
    @ObservationIgnored public var onLifecycleEvent: (@MainActor (SessionLifecycleEvent) -> Void)?

    private let preferences: PreferencesController
    private let dependencies: Dependencies
    private let logger = Logger.nudge("Session")
    @ObservationIgnored private var tracker = UserActivityTracker()
    @ObservationIgnored private var schedulerTask: Task<Void, Never>?
    @ObservationIgnored private var permissionWatchTask: Task<Void, Never>?
    @ObservationIgnored private var isScreenLocked = false
    @ObservationIgnored private var powerStatus: PowerStatus = .externalPower
    @ObservationIgnored private var heldAutomaticReasons: Set<PauseReason> = []

    public init(preferences: PreferencesController, dependencies: Dependencies) {
        self.preferences = preferences
        self.dependencies = dependencies
    }

    // MARK: - State

    public var phase: SessionPhase { machine.phase }
    public var activeSession: ActiveSession? { machine.activeSession }

    public var completedSummary: SessionSummary? {
        if case .completed(let summary) = machine.state { summary } else { nil }
    }

    /// Remaining times right now. Not observable on its own: callers re-query on their own cadence.
    public func timing() -> SessionTiming? {
        activeSession?.timing(at: dependencies.clock.now, date: dependencies.clock.date)
    }

    // MARK: - Lifecycle

    public func startMonitoring() {
        powerStatus = dependencies.powerMonitor.currentStatus
        heldAutomaticReasons = currentAutomaticReasons()
        dependencies.powerMonitor.startMonitoring { [weak self] status in
            self?.powerStatusDidChange(status)
        }
        dependencies.systemEvents.startMonitoring { [weak self] event in
            self?.handle(event)
        }
    }

    /// Stops all work and releases every power assertion. Call before the app exits.
    public func shutdown() {
        if let session = activeSession {
            let summary = session.summary(endedAt: dependencies.clock.now, date: dependencies.clock.date)
            onLifecycleEvent?(.ended(summary, reason: .appQuit))
        }
        schedulerTask?.cancel()
        schedulerTask = nil
        permissionWatchTask?.cancel()
        permissionWatchTask = nil
        dependencies.sleepPreventer.releaseAll()
        dependencies.powerMonitor.stopMonitoring()
        dependencies.systemEvents.stopMonitoring()
    }

    // MARK: - User intents

    /// Start, pause, or resume, depending on the current phase. Used by the main button and the shortcut.
    public func performPrimaryAction() {
        switch phase {
        case .ready, .completed, .failed, .permissionRequired: start()
        case .running, .waitingForIdle: pause()
        case .paused: resume()
        }
    }

    public func start() {
        guard !machine.isActive else { return }
        let configuration = preferences.configuration
        if configuration.mode.movesCursor, !dependencies.permissions.isTrusted {
            transition { machine in try machine.requirePermission() }
            return
        }
        let session = ActiveSession(
            configuration: configuration,
            startedAt: dependencies.clock.now,
            startDate: dependencies.clock.date
        )
        tracker = UserActivityTracker()
        transition { machine in try machine.start(session) }
        if preferences.preferences.automation.notifyOnCompletion {
            let notifier = dependencies.notifier
            Task { await notifier.requestAuthorizationIfNeeded() }
        }
    }

    public func pause() {
        let now = dependencies.clock.now
        transition { machine in try machine.pause(.user, at: now) }
    }

    public func resume() {
        let now = dependencies.clock.now
        transition { machine in try machine.resume(at: now) }
    }

    /// Ends the current session, or dismisses a completed, failed, or permission-required state.
    public func stop() {
        transition { machine in machine.reset() }
    }

    /// Returns from `completed` to `ready` once the user has seen the result.
    public func acknowledgeCompletion() {
        guard case .completed = phase else { return }
        transition { machine in machine.reset() }
    }

    /// Moves the pointer once with the current settings, outside of any session.
    public func previewMovement() async -> PreviewResult {
        guard !isMoving else { return .busy }
        guard dependencies.permissions.isTrusted else { return .permissionRequired }
        let result = await moveCursor(using: preferences.configuration.movement)
        rescheduleTimer()
        switch result {
        case .completed: return .moved
        case .interrupted: return .interrupted
        case .notDelivered: return dependencies.permissions.isTrusted ? .unavailable : .permissionRequired
        case .unavailable: return .unavailable
        }
    }

    /// Re-reads Accessibility access and resumes anything that was waiting for it.
    public func refreshPermissionStatus() {
        guard dependencies.permissions.isTrusted else { return }
        switch machine.state {
        case .permissionRequired:
            transition { machine in try machine.permissionGranted() }
        case .active(let session) where session.pauseReasons.contains(.accessibilityRevoked):
            let now = dependencies.clock.now
            transition { machine in try machine.clearPauseReason(.accessibilityRevoked, at: now) }
        default:
            break
        }
    }

    public func preferencesDidChange(from old: NudgePreferences, to new: NudgePreferences) {
        if case .permissionRequired = machine.state, !new.configuration.mode.movesCursor {
            transition { machine in machine.reset() }
        }
        let now = dependencies.clock.now
        let oldMovement = old.configuration.movement
        let newMovement = new.configuration.movement
        if oldMovement.interval != newMovement.interval, machine.activeSession?.movementInterval != nil {
            transition { machine in try machine.updateInterval(newMovement.interval.duration, at: now) }
        }
        let idleRulesChanged = oldMovement.onlyWhenIdle != newMovement.onlyWhenIdle
            || oldMovement.idleThreshold != newMovement.idleThreshold
        if idleRulesChanged, machine.activeSession?.isWaitingForIdle == true {
            transition { machine in try machine.requestIdleRecheck(at: now) }
        }
        if old.keepAwake != new.keepAwake {
            updateSleepPrevention()
        }
        if old.automation != new.automation {
            evaluateAutomation()
        }
    }

    // MARK: - Scheduling

    func nextDeadline() -> SessionInstant? {
        activeSession?.nextDeadline(at: dependencies.clock.now, date: dependencies.clock.date)
    }

    /// Handles whatever is due at the current time: expiry, a movement, or an idle re-check.
    func processDueWork() async {
        guard !isMoving, let session = activeSession else { return }
        let now = dependencies.clock.now
        if session.isExpired(at: now, date: dependencies.clock.date) {
            complete()
        } else if session.isMovementDue(at: now) {
            await attemptMovement(in: session.id, scheduledFor: session.nextMovement)
        } else if session.isIdleRecheckDue(at: now) {
            await attemptMovement(in: session.id, scheduledFor: nil)
        }
    }

    private func rescheduleTimer() {
        schedulerTask?.cancel()
        schedulerTask = nil
        guard machine.isActive else { return }
        let clock = dependencies.clock
        schedulerTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let deadline = self?.nextDeadline() else { return }
                do {
                    try await clock.sleep(until: deadline)
                } catch {
                    return
                }
                // A movement in flight always ends in a transition, which starts a fresh loop.
                guard !Task.isCancelled, let self, !self.isMoving else { return }
                await self.processDueWork()
            }
        }
    }

    private func attemptMovement(in sessionID: UUID, scheduledFor deadline: SessionInstant?) async {
        let movement = preferences.configuration.movement
        let now = dependencies.clock.now

        if movement.onlyWhenIdle {
            let systemIdle = dependencies.activityMonitor.timeSinceLastInput()
            let userIdle = tracker.userIdleTime(systemIdle: systemIdle, at: now)
            let threshold = movement.idleThreshold.duration
            guard userIdle >= threshold else {
                transition { machine in try machine.waitForIdle(recheckAt: now + (threshold - userIdle)) }
                return
            }
        }
        if dependencies.cursor.isMouseButtonPressed {
            userBecameActive(at: now, movement: movement, scheduledFor: deadline)
            return
        }
        guard dependencies.permissions.isTrusted else {
            transition { machine in try machine.pause(.accessibilityRevoked, at: now) }
            return
        }

        let result = await moveCursor(using: movement)

        guard let session = activeSession, session.id == sessionID, !session.isPaused else { return }
        let finished = dependencies.clock.now
        switch result {
        case .completed:
            transition { machine in try machine.recordMovement(scheduledFor: deadline, at: finished) }
        case .interrupted:
            userBecameActive(at: finished, movement: movement, scheduledFor: deadline)
        case .notDelivered where dependencies.permissions.isTrusted:
            transition { machine in try machine.skipMovement(scheduledFor: deadline, at: finished) }
        case .notDelivered:
            transition { machine in try machine.pause(.accessibilityRevoked, at: finished) }
        case .unavailable:
            transition { machine in machine.fail(.cursorUnavailable) }
        }
    }

    private func userBecameActive(at now: SessionInstant, movement: MovementConfiguration, scheduledFor deadline: SessionInstant?) {
        tracker.recordUserInput(at: now)
        if movement.onlyWhenIdle {
            transition { machine in try machine.waitForIdle(recheckAt: now + movement.idleThreshold.duration) }
        } else {
            transition { machine in try machine.skipMovement(scheduledFor: deadline, at: now) }
        }
    }

    private func moveCursor(using movement: MovementConfiguration) async -> CursorMoveResult {
        let cursor = dependencies.cursor
        guard let origin = cursor.currentLocation() else { return .unavailable }
        let path = MovementPathPlanner.path(
            style: movement.style,
            distance: movement.distance,
            from: origin,
            displays: cursor.displayBounds()
        )
        isMoving = true
        let start = dependencies.clock.now
        // Unstructured so cancelling the scheduler never cuts a movement short mid-path.
        let result = await Task { await cursor.move(along: path) }.value
        tracker.recordSyntheticInput(from: start, to: dependencies.clock.now)
        isMoving = false
        return result
    }

    private func complete() {
        let now = dependencies.clock.now
        let date = dependencies.clock.date
        var summary: SessionSummary?
        transition { machine in summary = try machine.complete(at: now, date: date) }
        guard let summary, preferences.preferences.automation.notifyOnCompletion else { return }
        let notifier = dependencies.notifier
        Task { await notifier.notifySessionCompleted(summary) }
    }

    // MARK: - Transitions and side effects

    private func transition(_ change: (inout SessionStateMachine) throws -> Void) {
        let before = machine
        do {
            try change(&machine)
        } catch {
            logger.debug("Ignored transition: \(String(describing: error), privacy: .public)")
            return
        }
        reportLifecycle(since: before)
        updateSleepPrevention()
        rescheduleTimer()
        updatePermissionWatch()
    }

    private func updateSleepPrevention() {
        var request = SleepPreventionRequest.none
        if let session = activeSession, !session.isPaused, session.mode.keepsAwake {
            let options = preferences.preferences.keepAwake
            request = SleepPreventionRequest(
                preventSystemSleep: options.preventSystemSleep,
                preventDisplaySleep: options.preventDisplaySleep
            )
        }
        do {
            try dependencies.sleepPreventer.apply(request)
        } catch {
            logger.error("Power assertion failed with code \(error.code, privacy: .public)")
            dependencies.sleepPreventer.releaseAll()
            let before = machine
            machine.fail(.sleepPreventionUnavailable)
            reportLifecycle(since: before)
            rescheduleTimer()
            updatePermissionWatch()
        }
    }

    /// Compares the state before a change with the state now, so every path into or out of a session
    /// reports exactly once.
    private func reportLifecycle(since before: SessionStateMachine) {
        guard let onLifecycleEvent else { return }
        if let ended = before.activeSession, machine.activeSession?.id != ended.id {
            let fallback = ended.summary(endedAt: dependencies.clock.now, date: dependencies.clock.date)
            switch machine.state {
            case .completed(let summary): onLifecycleEvent(.ended(summary, reason: .completed))
            case .failed(let failure): onLifecycleEvent(.ended(fallback, reason: .failed(failure)))
            default: onLifecycleEvent(.ended(fallback, reason: .stopped))
            }
        }
        if let started = machine.activeSession, before.activeSession?.id != started.id {
            onLifecycleEvent(.started(preferences.configuration, keepAwake: preferences.preferences.keepAwake))
        }
        if machine.phase == .permissionRequired, before.phase != .permissionRequired {
            onLifecycleEvent(.accessNeeded(duringSession: machine.isActive))
        }
        if let previous = before.activeSession, let session = machine.activeSession, previous.id == session.id {
            if !previous.isPaused, let reason = session.pauseReasons.min(), reason != .accessibilityRevoked {
                onLifecycleEvent(.paused(reason))
            } else if previous.isPaused, !session.isPaused, let reason = previous.pauseReasons.min() {
                onLifecycleEvent(.resumed(after: reason))
            }
        }
    }

    private func updatePermissionWatch() {
        guard phase == .permissionRequired else {
            permissionWatchTask?.cancel()
            permissionWatchTask = nil
            return
        }
        guard permissionWatchTask == nil else { return }
        let clock = dependencies.clock
        permissionWatchTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await clock.sleep(until: clock.now + Self.permissionPollInterval)
                } catch {
                    return
                }
                self?.refreshPermissionStatus()
            }
        }
    }

    // MARK: - Automation

    private func handle(_ event: SystemEvent) {
        switch event {
        case .screenLocked:
            isScreenLocked = true
            evaluateAutomation()
        case .screenUnlocked:
            isScreenLocked = false
            evaluateAutomation()
        case .didWake:
            rescheduleTimer()
        }
    }

    private func powerStatusDidChange(_ status: PowerStatus) {
        powerStatus = status
        evaluateAutomation()
    }

    private func currentAutomaticReasons() -> Set<PauseReason> {
        AutomationPolicy.pauseReasons(
            isScreenLocked: isScreenLocked,
            power: powerStatus,
            preferences: preferences.preferences.automation
        )
    }

    /// Automatic pausing is edge-triggered: a condition pauses the session when it starts holding and
    /// resumes it when it stops. A manual resume overrides a condition until it changes again.
    private func evaluateAutomation() {
        let current = currentAutomaticReasons()
        let appeared = current.subtracting(heldAutomaticReasons)
        let cleared = heldAutomaticReasons.subtracting(current)
        heldAutomaticReasons = current
        guard machine.isActive, !appeared.isEmpty || !cleared.isEmpty else { return }
        let now = dependencies.clock.now
        transition { machine in
            for reason in appeared.sorted() {
                try machine.pause(reason, at: now)
            }
            for reason in cleared.sorted() {
                try machine.clearPauseReason(reason, at: now)
            }
        }
    }
}
