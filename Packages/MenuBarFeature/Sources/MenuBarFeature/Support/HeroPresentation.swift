import Foundation
import NudgeCore
import NudgeDesignSystem

/// What the countdown section shows for a given state.
public struct HeroPresentation: Equatable, Sendable {
    public enum Value: Equatable, Sendable {
        case countdown(String)
        case title(String)
    }

    public let caption: String
    public let value: Value
    public let detail: String
    /// From 1 (full) down to 0.
    public let progress: Double
    public let tone: StatusTone
    public let symbolName: String
    public let accessibilityLabel: String
}

enum HeroPresenter {
    struct Input {
        var phase: SessionPhase
        var configuration: SessionConfiguration
        var session: ActiveSession?
        var timing: SessionTiming?
        var summary: SessionSummary?
    }

    static func presentation(for input: Input) -> HeroPresentation {
        let mode = input.session?.mode ?? input.configuration.mode
        switch input.phase {
        case .ready:
            return ready(input.configuration)
        case .running:
            return running(mode: mode, duration: input.session?.duration ?? input.configuration.duration, timing: input.timing)
        case .waitingForIdle:
            return waiting(threshold: input.configuration.movement.idleThreshold)
        case .paused(let reason):
            return paused(reason, mode: mode, duration: input.session?.duration ?? input.configuration.duration, timing: input.timing)
        case .permissionRequired:
            return make(
                caption: "Accessibility",
                value: .title("Access needed"),
                detail: "Allow Nudge in System Settings to move the pointer.",
                tone: .caution,
                symbol: "cursorarrow.slash"
            )
        case .completed:
            return make(
                caption: "Session complete",
                value: .title("All done"),
                detail: input.summary.map(summaryText) ?? "",
                tone: .active,
                symbol: "checkmark"
            )
        case .failed(let failure):
            return make(
                caption: "Stopped",
                value: .title("Couldn’t continue"),
                detail: failure.message,
                tone: .critical,
                symbol: "exclamationmark.triangle"
            )
        }
    }

    private static func ready(_ configuration: SessionConfiguration) -> HeroPresentation {
        let interval = configuration.movement.interval
        if configuration.mode.movesCursor {
            return make(
                caption: "Ready",
                value: .countdown(CountdownFormatter.string(for: interval.duration)),
                spokenValue: interval.everyLabel,
                detail: "\(interval.everyLabel) · \(configuration.duration.label)",
                progress: 0,
                tone: .neutral,
                symbol: "cursorarrow"
            )
        }
        return make(
            caption: "Ready",
            value: .title("Keep awake"),
            detail: configuration.duration.label,
            progress: 0,
            tone: .neutral,
            symbol: "cup.and.saucer"
        )
    }

    private static func running(mode: ActivityMode, duration: SessionDuration, timing: SessionTiming?) -> HeroPresentation {
        guard let timing else {
            return make(caption: "Running", value: .title("Active"), detail: "", tone: .active, symbol: "cursorarrow.motionlines")
        }
        if let untilNext = timing.untilNextMovement, let interval = timing.movementInterval {
            return make(
                caption: "Next nudge",
                value: .countdown(CountdownFormatter.string(for: untilNext)),
                spokenValue: "in \(DurationText.spoken(untilNext))",
                detail: sessionDetail(duration: duration, timing: timing),
                progress: ratio(untilNext, of: interval),
                tone: .active,
                symbol: "cursorarrow.motionlines"
            )
        }
        if let remaining = timing.sessionRemaining, let length = timing.sessionLength {
            return make(
                caption: "Time left",
                value: .countdown(CountdownFormatter.string(for: remaining)),
                spokenValue: DurationText.spoken(remaining),
                detail: endText(timing) ?? "",
                progress: ratio(remaining, of: length),
                tone: .active,
                symbol: mode.keepsAwake ? "cup.and.saucer.fill" : "cursorarrow.motionlines"
            )
        }
        return make(
            caption: "Awake for",
            value: .countdown(CountdownFormatter.string(for: timing.activeTime)),
            spokenValue: DurationText.spoken(timing.activeTime),
            detail: "No time limit",
            tone: .active,
            symbol: "cup.and.saucer.fill"
        )
    }

    private static func waiting(threshold: IdleThreshold) -> HeroPresentation {
        make(
            caption: "Waiting",
            value: .title("You’re active"),
            detail: "Resumes after \(threshold.label) idle",
            tone: .calm,
            symbol: "hourglass"
        )
    }

    private static func paused(_ reason: PauseReason, mode: ActivityMode, duration: SessionDuration, timing: SessionTiming?) -> HeroPresentation {
        let detail = reason == .user ? timing.map { sessionDetail(duration: duration, timing: $0) } ?? "" : reason.title
        if let untilNext = timing?.untilNextMovement, let interval = timing?.movementInterval {
            return make(
                caption: "Paused",
                value: .countdown(CountdownFormatter.string(for: untilNext)),
                spokenValue: "\(DurationText.spoken(untilNext)) until the next nudge",
                detail: detail,
                progress: ratio(untilNext, of: interval),
                tone: .caution,
                symbol: "pause.fill"
            )
        }
        return make(caption: "Paused", value: .title("On hold"), detail: detail, tone: .caution, symbol: "pause.fill")
    }

    private static func sessionDetail(duration: SessionDuration, timing: SessionTiming) -> String {
        switch duration {
        case .indefinite:
            "No time limit"
        case .length:
            timing.sessionRemaining.map { "\(CountdownFormatter.string(for: $0)) left in session" } ?? ""
        case .until:
            endText(timing) ?? ""
        }
    }

    private static func endText(_ timing: SessionTiming) -> String? {
        timing.sessionEndDate.map { "Ends at \($0.formatted(date: .omitted, time: .shortened))" }
    }

    private static func summaryText(_ summary: SessionSummary) -> String {
        let duration = DurationText.abbreviated(summary.activeDuration)
        guard summary.mode.movesCursor, summary.movementCount > 0 else { return "Active for \(duration)" }
        let nudges = summary.movementCount == 1 ? "1 nudge" : "\(summary.movementCount) nudges"
        return "Active for \(duration) · \(nudges)"
    }

    private static func ratio(_ part: Duration, of whole: Duration) -> Double {
        let total = whole.timeInterval
        guard total > 0 else { return 0 }
        return min(max(part.timeInterval / total, 0), 1)
    }

    private static func make(
        caption: String,
        value: HeroPresentation.Value,
        spokenValue: String? = nil,
        detail: String,
        progress: Double = 1,
        tone: StatusTone,
        symbol: String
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
            accessibilityLabel: [caption, valueText, detail].filter { !$0.isEmpty }.joined(separator: ", ")
        )
    }
}
