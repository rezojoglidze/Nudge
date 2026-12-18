import AppKit
import Foundation
@testable import MenuBarFeature
import NudgeDesignSystem
import Testing

@Suite("Countdown schedule")
struct CountdownScheduleTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1_000)

    @Test func inactiveScheduleRendersOnce() {
        let entries = Array(CountdownSchedule(isActive: false, anchor: nil).entries(from: start, mode: .normal).prefix(3))
        #expect(entries == [start])
    }

    @Test func activeScheduleTicksOnTheAnchorsSecondBoundaries() throws {
        let anchor = start.addingTimeInterval(42.3)
        let entries = Array(CountdownSchedule(isActive: true, anchor: anchor).entries(from: start, mode: .normal).prefix(4))
        #expect(entries.count == 4)
        #expect(entries[0] == start)
        let first = try #require(entries.dropFirst().first).timeIntervalSince(start)
        #expect(abs(first - 0.305) < 0.0001)
        #expect(abs(entries[2].timeIntervalSince(entries[1]) - 1) < 0.0001)
        #expect(abs(entries[3].timeIntervalSince(entries[2]) - 1) < 0.0001)
    }
}

@Suite("Menu bar icon rendering")
@MainActor
struct MenuBarIconRendererTests {
    @Test func iconsAreTemplateImagesSoTheMenuBarCanTintThem() {
        #expect(MenuBarIconRenderer.image(symbolName: "cursorarrow", text: nil).isTemplate)
        #expect(MenuBarIconRenderer.image(symbolName: "cursorarrow", text: "0:42").isTemplate)
    }

    @Test func countdownWidthDoesNotChangeAsDigitsChange() {
        let first = MenuBarIconRenderer.image(symbolName: "cursorarrow.motionlines", text: "0:11").size.width
        let second = MenuBarIconRenderer.image(symbolName: "cursorarrow.motionlines", text: "0:48").size.width
        let bare = MenuBarIconRenderer.image(symbolName: "cursorarrow.motionlines", text: nil).size.width
        #expect(first == second)
        #expect(first > bare)
    }
}
