import Foundation
import NudgeCore
import NudgeDesignSystem

/// What the live session meter shows: either a countdown with its caption, or a state title with an
/// explanation. Each clock is labeled with what it measures.
public struct HeroPresentation: Equatable, Sendable {
    public enum Value: Equatable, Sendable {
        case countdown(String)
        case title(String)
    }

    /// Above a countdown: "Next nudge in", "Time remaining".
    public let caption: String
    public let value: Value
    /// Under a title: why the session is waiting or paused, and what happens next.
    public let detail: String
    /// From 1 (full) down to 0.
    public let progress: Double
    public let tone: StatusTone
    public let symbolName: String
    /// The Duration row: "Until stopped", "12:30 left", "Ends at 5:30 PM".
    public let durationDetail: String
    public let accessibilityLabel: String
}

enum HeroPresenter {
    struct Input {
        var phase: SessionPhase
        var configuration: SessionConfiguration
        var session: ActiveSession?
        var timing: SessionTiming?
    }

    static func presentation(for input: Input) -> HeroPresentation {
        let mode = input.session?.mode ?? input.configuration.mode
        let duration = input.session?.duration ?? input.configuration.duration
        let durationDetail = durationText(duration, timing: input.timing)
        switch input.phase {
        case .waitingForIdle:
            return waiting(threshold: input.configuration.movement.idleThreshold, mode: mode, durationDetail: durationDetail)
        case .paused(let reason):
            return paused(reason, mode: mode, timing: input.timing, durationDetail: durationDetail)
        case .permissionRequired:
            return make(
                value: .title("Access needed"),
                detail: "Accessibility was turned off. Nudge resumes when you allow it again.",
                progress: progress(of: input.timing),
                tone: .caution,
                symbol: "cursorarrow.slash",
                durationDetail: durationDetail
            )
        case .ready, .running, .completed, .failed:
            return running(mode: mode, timing: input.timing, durationDetail: durationDetail)
        }
    }

    private static func running(mode: ActivityMode, timing: SessionTiming?, durationDetail: String) -> HeroPresentation {
        guard let timing else {
            return make(value: .title("Running"), detail: "", tone: .active, symbol: mode.symbolName, durationDetail: durationDetail)
        }
        if let untilNext = timing.untilNextMovement, let interval = timing.movementInterval,
           !(timing.sessionRemaining.map { $0 <= untilNext } ?? false) {
            return make(
                caption: "Next nudge in",
                value: .countdown(CountdownFormatter.string(for: untilNext)),
                spokenValue: DurationText.spoken(untilNext),
                progress: ratio(untilNext, of: interval),
                tone: .active,
                symbol: mode.symbolName,
                durationDetail: durationDetail
            )
        }
        if let remaining = timing.sessionRemaining, let length = timing.sessionLength {
            let endsFirst = timing.untilNextMovement.map { remaining <= $0 } ?? false
            return make(
                caption: endsFirst ? "Session ends in" : "Time remaining",
                value: .countdown(CountdownFormatter.string(for: remaining)),
                spokenValue: DurationText.spoken(remaining),
                progress: ratio(remaining, of: length),
                tone: .active,
                symbol: mode.symbolName,
                durationDetail: durationDetail
            )
        }
        return make(
            caption: mode.keepsAwake ? "Awake for" : "Running for",
            value: .countdown(CountdownFormatter.string(for: timing.activeTime)),
            spokenValue: DurationText.spoken(timing.activeTime),
            progress: 1,
            tone: .active,
            symbol: mode.symbolName,
            durationDetail: durationDetail
        )
    }

    /// No countdown: the next check is only the earliest moment idle could begin, so a ticking clock
    /// would mislead whenever the person keeps working.
    private static func waiting(threshold: IdleThreshold, mode: ActivityMode, durationDetail: String) -> HeroPresentation {
        let awake = mode.keepsAwake ? " Your Mac stays awake meanwhile." : ""
        return make(
            value: .title("Waiting for idle"),
            detail: "Nudges after \(DurationText.spoken(threshold.duration)) without keyboard, mouse or trackpad input.\(awake)",
            progress: 0,
            tone: .calm,
            symbol: "moon",
            durationDetail: durationDetail
        )
    }

    private static func paused(_ reason: PauseReason, mode: ActivityMode, timing: SessionTiming?, durationDetail: String) -> HeroPresentation {
        let sleep = mode.keepsAwake ? " Your Mac can sleep while paused." : ""
        return make(
            value: .title(reason.title),
            detail: pauseDetail(reason) + sleep,
            progress: progress(of: timing),
            tone: .caution,
            symbol: "pause",
            durationDetail: durationDetail
        )
    }

    private static func pauseDetail(_ reason: PauseReason) -> String {
        switch reason {
        case .user: "Resume when you’re ready. Time stays where it is."
        case .screenLocked: "Resumes when you unlock your Mac."
        case .lowBattery: "Resumes after the battery charges."
        case .onBatteryPower: "Resumes when you connect power."
        case .accessibilityRevoked: "Resumes when you allow Accessibility access."
        }
    }

    /// Where the ring is held while time stands still.
    private static func progress(of timing: SessionTiming?) -> Double {
        if let untilNext = timing?.untilNextMovement, let interval = timing?.movementInterval {
            return ratio(untilNext, of: interval)
        }
        if let remaining = timing?.sessionRemaining, let length = timing?.sessionLength {
            return ratio(remaining, of: length)
        }
        return 0
    }

    private static func durationText(_ duration: SessionDuration, timing: SessionTiming?) -> String {
        switch duration {
        case .indefinite:
            "Until stopped"
        case .length(let length):
            timing?.sessionRemaining.map { "\(CountdownFormatter.string(for: $0)) left" } ?? length.label
        case .until:
            timing?.sessionEndDate.map { "Ends at \($0.formatted(date: .omitted, time: .shortened))" } ?? duration.label
        }
    }

    static func summaryText(_ summary: SessionSummary) -> String {
        let duration = DurationText.abbreviated(summary.activeDuration)
        guard summary.mode.movesCursor, summary.movementCount > 0 else { return "Active for \(duration)." }
        let nudges = summary.movementCount == 1 ? "1 nudge" : "\(summary.movementCount) nudges"
        return "Active for \(duration) · \(nudges)."
    }

    private static func ratio(_ part: Duration, of whole: Duration) -> Double {
        let total = whole.timeInterval
        guard total > 0 else { return 0 }
        return min(max(part.timeInterval / total, 0), 1)
    }

    private static func make(
        caption: String = "",
        value: HeroPresentation.Value,
        spokenValue: String? = nil,
        detail: String = "",
        progress: Double = 1,
        tone: StatusTone,
        symbol: String,
        durationDetail: String
    ) -> HeroPresentation {
        let valueText: String = switch value {
        case .countdown(let text): spokenValue ?? text
        case .title(let text): text
        }
        return HeroPresentation(
            caption: caption,
            value: value,
            detail: detail,
            progress: progress,
            tone: tone,
            symbolName: symbol,
            durationDetail: durationDetail,
            accessibilityLabel: [caption, valueText, detail].filter { !$0.isEmpty }.joined(separator: ", ")
        )
    }
}
