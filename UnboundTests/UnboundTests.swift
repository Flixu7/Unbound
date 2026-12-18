import SwiftData
import SwiftUI
import XCTest
@testable import Unbound
@testable import UnboundCore

final class UnboundTests: XCTestCase {
    func testStreakDSTAndTimezonePreservation() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Warsaw")!

        let start = cal.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 12))!
        let relapse = cal.date(from: DateComponents(year: 2026, month: 3, day: 30, hour: 21))!
        let now = cal.date(from: DateComponents(year: 2026, month: 4, day: 2, hour: 9))!

        let summary = StreakCalculator().calculate(
            journeyStartDate: start,
            relapseDates: [relapse],
            now: now,
            calendar: cal
        )

        XCTAssertEqual(summary.currentStreakDays, 2)
        XCTAssertEqual(summary.longestStreakDays, 2)
        XCTAssertEqual(summary.totalCleanDays, 4)
    }

    func testRiskAnalyticsDetectsNightAndWeekendPeak() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Warsaw")!

        let saturdayNight = cal.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 23))!
        let events = [
            RiskEventSample(timestamp: saturdayNight, weight: 2.0, triggers: ["Nuda", "Późna pora"])
        ]

        let report = RiskAnalyticsEngine().analyzeSamples(riskEvents: events, checkIns: [], calendar: cal)
        XCTAssertEqual(report.highestRiskTimeOfDay, .night)
        XCTAssertEqual(report.highestRiskWeekday, .saturday)
        XCTAssertEqual(report.topTriggers.count, 2)
    }

    @MainActor
    func testSharedDesignComponentsRenderInDarkModeAndDynamicType() throws {
        let content = VStack(alignment: .leading, spacing: UnboundTheme.Spacing.md) {
            UnboundRowLabel(
                title: "Wpis dnia",
                subtitle: "16:00 · Brak pociągu",
                systemImage: UnboundTheme.Icons.entry
            )
            UnboundMetricCell(title: "Aktualna seria", value: "12 dni")
            TagChip(title: "Stres", isSelected: true) {}
            Button("Zapisz") {}
                .buttonStyle(UnboundPrimaryButtonStyle())
        }
        .padding(UnboundTheme.Spacing.lg)
        .frame(width: 390)
        .background(UnboundTheme.Colors.surface)
        .preferredColorScheme(.dark)

        let renderer = ImageRenderer(content: content)
        renderer.scale = 2.0
        let image = try XCTUnwrap(renderer.uiImage)
        XCTAssertGreaterThan(image.size.width, 350)
        XCTAssertGreaterThan(image.size.height, 150)

        let accessibleRenderer = ImageRenderer(
            content: content.environment(\.dynamicTypeSize, .accessibility2)
        )
        accessibleRenderer.scale = 2.0
        let accessibleImage = try XCTUnwrap(accessibleRenderer.uiImage)
        XCTAssertGreaterThan(accessibleImage.size.height, image.size.height)
    }

    @MainActor
    func testTimelineComponentsRenderMultipleEntriesAndSummary() throws {
        let now = Date()
        let entries = [
            DayEntry(timestamp: now.addingTimeInterval(-3600), intensity: 0, note: "Spokojnie"),
            DayEntry(timestamp: now, intensity: 9, note: "Bardzo silny impuls")
        ]

        let content = VStack(alignment: .leading, spacing: UnboundTheme.Spacing.md) {
            UnboundDailySummaryStrip(entries: entries)
            ForEach(entries) { entry in
                DayEntryRowView(entry: entry)
            }
        }
        .padding(UnboundTheme.Spacing.lg)
        .frame(width: 390)
        .background(UnboundTheme.Colors.surface)
        .preferredColorScheme(.dark)

        let renderer = ImageRenderer(content: content)
        renderer.scale = 2.0
        let image = try XCTUnwrap(renderer.uiImage)
        XCTAssertGreaterThan(image.size.width, 350)
        XCTAssertGreaterThan(image.size.height, 120)
    }
}
