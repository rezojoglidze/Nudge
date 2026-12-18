import Foundation
import Testing
@testable import NudgeCore

@Suite("Configuration validation")
struct ValidationTests {
    @Test("Intervals inside the supported range are accepted", arguments: [5, 15, 60, 300, 3_600])
    func validIntervals(seconds: Int) throws {
        #expect(try MovementInterval(seconds: seconds).seconds == seconds)
    }

    @Test("Intervals outside the supported range are rejected", arguments: [-1, 0, 4, 3_601])
    func invalidIntervals(seconds: Int) {
        #expect(throws: ConfigurationError.intervalOutOfRange(seconds: seconds)) {
            try MovementInterval(seconds: seconds)
        }
    }

    @Test func intervalClampingStaysInRange() {
        #expect(MovementInterval.clamped(seconds: 1).seconds == MovementInterval.range.lowerBound)
        #expect(MovementInterval.clamped(seconds: 99_999).seconds == MovementInterval.range.upperBound)
    }

    @Test func intervalPresetsMatchTheProductSpec() {
        #expect(MovementInterval.presets.map(\.seconds) == [15, 30, 60, 300])
        #expect(MovementInterval.default.isPreset)
    }

    @Test("Distances are validated", arguments: [(0, false), (1, true), (64, true), (65, false)])
    func distances(points: Int, isValid: Bool) {
        #expect(((try? MovementDistance(points: points)) != nil) == isValid)
    }

    @Test("Session lengths are validated", arguments: [(0, false), (1, true), (1_440, true), (1_441, false)])
    func sessionLengths(minutes: Int, isValid: Bool) {
        #expect(((try? SessionLength(minutes: minutes)) != nil) == isValid)
    }

    @Test func sessionLengthPresetsMatchTheProductSpec() {
        #expect(SessionLength.presets.map(\.minutes) == [15, 30, 60, 120, 240])
    }

    @Test("Idle thresholds are validated", arguments: [(4, false), (5, true), (1_800, true), (1_801, false)])
    func idleThresholds(seconds: Int, isValid: Bool) {
        #expect(((try? IdleThreshold(seconds: seconds)) != nil) == isValid)
    }

    @Test func timeOfDayRejectsImpossibleValues() {
        #expect(throws: ConfigurationError.self) { try TimeOfDay(hour: 24, minute: 0) }
        #expect(throws: ConfigurationError.self) { try TimeOfDay(hour: 12, minute: 60) }
        #expect((try? TimeOfDay(hour: 23, minute: 59)) != nil)
    }

    @Test func timeOfDayRollsOverToTomorrowWhenAlreadyPassed() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: 18, minute: 0)))
        let earlier = try TimeOfDay(hour: 17, minute: 30)
        let later = try TimeOfDay(hour: 19, minute: 15)

        let nextEarlier = earlier.nextOccurrence(after: now, calendar: calendar)
        let nextLater = later.nextOccurrence(after: now, calendar: calendar)

        #expect(nextEarlier.timeIntervalSince(now) == 23.5 * 3_600)
        #expect(nextLater.timeIntervalSince(now) == 1.25 * 3_600)
    }

    @Test func keepAwakeOptionsNeverDisableEverything() {
        let options = KeepAwakeOptions(preventSystemSleep: false, preventDisplaySleep: false)
        #expect(options.preventSystemSleep)

        #expect(KeepAwakeOptions.default.settingPreventSystemSleep(false) == .default)

        let displayOnly = KeepAwakeOptions.default.settingPreventDisplaySleep(true).settingPreventSystemSleep(false)
        #expect(!displayOnly.preventSystemSleep && displayOnly.preventDisplaySleep)
        #expect(displayOnly.settingPreventDisplaySleep(false) == displayOnly)
    }

    @Test func batteryThresholdIsClamped() {
        var automation = AutomationPreferences.default
        automation.lowBatteryThreshold = 99
        #expect(automation.lowBatteryThreshold == AutomationPreferences.lowBatteryThresholdRange.upperBound)
    }
}

@Suite("Global shortcuts")
struct GlobalShortcutTests {
    @Test func shortcutsRequireACommandOptionOrControlModifier() {
        #expect(throws: ShortcutValidationError.missingModifier) {
            try GlobalShortcut(keyCode: 45, modifiers: [.shift], keyLabel: "N")
        }
        #expect(throws: ShortcutValidationError.missingModifier) {
            try GlobalShortcut(keyCode: 45, modifiers: [], keyLabel: "N")
        }
        #expect((try? GlobalShortcut(keyCode: 45, modifiers: [.option], keyLabel: "N")) != nil)
    }

    @Test func functionKeysMayStandAlone() throws {
        let shortcut = try GlobalShortcut(keyCode: 96, modifiers: [], keyLabel: "F5")
        #expect(shortcut.displayString == "F5")
    }

    @Test func modifiersDisplayInAppleOrder() {
        let modifiers: ShortcutModifiers = [.command, .shift, .option, .control]
        #expect(modifiers.symbols == "⌃⌥⇧⌘")
        #expect(GlobalShortcut.default.displayString == "⌃⌥⌘N")
    }

    @Test func specialKeysHaveReadableLabels() {
        #expect(GlobalShortcut.specialKeyLabel(for: 49) == "Space")
        #expect(GlobalShortcut.specialKeyLabel(for: 122) == "F1")
        #expect(GlobalShortcut.specialKeyLabel(for: 0) == nil)
    }
}
