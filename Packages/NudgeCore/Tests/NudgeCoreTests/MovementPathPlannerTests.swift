import CoreGraphics
import Testing
@testable import NudgeCore

@Suite("Movement path planning")
struct MovementPathPlannerTests {
    private let display = CGRect(x: 0, y: 0, width: 1440, height: 900)
    private let center = CGPoint(x: 700, y: 450)
    private let distance = MovementDistance.default

    @Test("Every style returns to its origin", arguments: MovementStyle.allCases)
    func returnsToOrigin(style: MovementStyle) {
        let path = MovementPathPlanner.path(style: style, distance: distance, from: center, displays: [display])
        #expect(path.count >= 2)
        #expect(path.last == center)
    }

    @Test("Every point stays on the display, even in corners", arguments: MovementStyle.allCases)
    func staysOnDisplay(style: MovementStyle) {
        let bounds = MovementPathPlanner.movableBounds(containing: .zero, displays: [display])
        let corners = [
            CGPoint(x: 0, y: 0), CGPoint(x: 1439, y: 0), CGPoint(x: 0, y: 899), CGPoint(x: 1439, y: 899),
        ]
        for corner in corners {
            let path = MovementPathPlanner.path(style: style, distance: .clamped(points: 64), from: corner, displays: [display])
            #expect(path.allSatisfy(bounds.containsInclusive), "\(style) left the display from \(corner)")
        }
    }

    @Test func horizontalMovesByTheConfiguredDistance() throws {
        let path = MovementPathPlanner.path(style: .horizontal, distance: distance, from: center, displays: [display])
        let farthest = try #require(path.map { abs($0.x - center.x) }.max())
        #expect(farthest == CGFloat(distance.points))
        #expect(path.allSatisfy { $0.y == center.y })
    }

    @Test func horizontalFlipsAtTheRightEdge() {
        let edge = CGPoint(x: 1439, y: 450)
        let path = MovementPathPlanner.path(style: .horizontal, distance: distance, from: edge, displays: [display])
        #expect(path.allSatisfy { $0.x <= edge.x })
    }

    @Test func verticalMovesOnlyVertically() {
        let path = MovementPathPlanner.path(style: .vertical, distance: distance, from: center, displays: [display])
        #expect(path.allSatisfy { $0.x == center.x })
        #expect(path.contains { $0.y != center.y })
    }

    @Test func subtleMovesOnePointRegardlessOfDistance() {
        let path = MovementPathPlanner.path(style: .subtle, distance: .clamped(points: 64), from: center, displays: [display])
        #expect(path == [CGPoint(x: 701, y: 451), center])
    }

    @Test func circularTracesALoopOfTheConfiguredDiameter() throws {
        let path = MovementPathPlanner.path(style: .circular, distance: .clamped(points: 20), from: center, displays: [display])
        let farthest = try #require(path.map { hypot($0.x - center.x, $0.y - center.y) }.max())
        #expect(abs(farthest - 20) < 0.5)
        #expect(path.count == MovementPathPlanner.circleSteps)
    }

    @Test func pathsStayOnASecondaryDisplayWithNegativeCoordinates() {
        let secondary = CGRect(x: -1920, y: -200, width: 1920, height: 1080)
        let origin = CGPoint(x: -1, y: 300)
        let bounds = MovementPathPlanner.movableBounds(containing: origin, displays: [display, secondary])
        let path = MovementPathPlanner.path(style: .horizontal, distance: distance, from: origin, displays: [display, secondary])
        #expect(bounds.minX == -1920)
        #expect(path.allSatisfy(bounds.containsInclusive))
    }

    @Test func originBetweenDisplaysUsesTheNearestOne() {
        let origin = CGPoint(x: 1500, y: 450)
        let bounds = MovementPathPlanner.movableBounds(containing: origin, displays: [display])
        #expect(bounds.maxX == 1439)
    }
}

@Suite("User activity attribution")
struct UserActivityTrackerTests {
    private func instant(_ seconds: Int) -> SessionInstant { SessionInstant(offset: .seconds(seconds)) }

    @Test func reportsSystemIdleWhenNudgeHasNotMoved() {
        var tracker = UserActivityTracker()
        #expect(tracker.userIdleTime(systemIdle: .seconds(42), at: instant(100)) == .seconds(42))
    }

    @Test func inputDuringANudgeIsAttributedToNudge() {
        var tracker = UserActivityTracker()
        _ = tracker.userIdleTime(systemIdle: .seconds(300), at: instant(100))
        tracker.recordSyntheticInput(from: instant(100), to: instant(100))

        let idle = tracker.userIdleTime(systemIdle: .seconds(60), at: instant(160))

        #expect(idle == .seconds(360))
    }

    @Test func inputAfterANudgeIsAttributedToTheUser() {
        var tracker = UserActivityTracker()
        _ = tracker.userIdleTime(systemIdle: .seconds(300), at: instant(100))
        tracker.recordSyntheticInput(from: instant(100), to: instant(100))

        let idle = tracker.userIdleTime(systemIdle: .seconds(5), at: instant(160))

        #expect(idle == .seconds(5))
    }

    @Test func explicitUserInputResetsIdleTime() {
        var tracker = UserActivityTracker()
        tracker.recordSyntheticInput(from: instant(100), to: instant(100))
        tracker.recordUserInput(at: instant(100))
        #expect(tracker.userIdleTime(systemIdle: .seconds(20), at: instant(120)) == .seconds(20))
    }
}

@Suite("Automation policy")
struct AutomationPolicyTests {
    private let battery = PowerStatus(hasBattery: true, isOnBatteryPower: true, batteryLevel: 15)

    @Test func lockingPausesOnlyWhenEnabled() {
        var preferences = AutomationPreferences.default
        #expect(AutomationPolicy.pauseReasons(isScreenLocked: true, power: .externalPower, preferences: preferences) == [.screenLocked])
        preferences.pauseWhenScreenLocked = false
        #expect(AutomationPolicy.pauseReasons(isScreenLocked: true, power: .externalPower, preferences: preferences).isEmpty)
    }

    @Test func lowBatteryPausesOnlyWhileDischarging() {
        let preferences = AutomationPreferences.default
        #expect(AutomationPolicy.pauseReasons(isScreenLocked: false, power: battery, preferences: preferences) == [.lowBattery])
        var charging = battery
        charging.isOnBatteryPower = false
        #expect(AutomationPolicy.pauseReasons(isScreenLocked: false, power: charging, preferences: preferences).isEmpty)
    }

    @Test func batteryPowerPausesWhenRequested() {
        var preferences = AutomationPreferences.default
        preferences.pauseOnBatteryPower = true
        var healthy = battery
        healthy.batteryLevel = 80
        #expect(AutomationPolicy.pauseReasons(isScreenLocked: false, power: healthy, preferences: preferences) == [.onBatteryPower])
    }

    @Test func pauseReasonPriorityPutsPermissionFirstAndUserLast() {
        #expect(PauseReason.allCases.sorted().first == .accessibilityRevoked)
        #expect(PauseReason.allCases.sorted().last == .user)
    }
}
