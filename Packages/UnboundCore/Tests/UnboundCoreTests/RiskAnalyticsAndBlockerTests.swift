import SwiftData
import XCTest
@testable import UnboundCore

final class RiskAnalyticsTests: XCTestCase {
    private let engine = RiskAnalyticsEngine()

    private func warsawCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Warsaw")!
        return calendar
    }

    private func makeDate(year: Int, month: Int, day: Int, hour: Int, calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    func testIdentifiesTopTriggersHighestRiskTimeAndWeekday() {
        let cal = warsawCalendar()
        // 2026-12-11 to piątek, 2026-12-12 to sobota, 2026-12-14 to poniedziałek
        let fridayNight = makeDate(year: 2026, month: 12, day: 11, hour: 23, calendar: cal)
        let fridayEvening = makeDate(year: 2026, month: 12, day: 11, hour: 20, calendar: cal)
        let saturdayNight = makeDate(year: 2026, month: 12, day: 12, hour: 1, calendar: cal)
        let mondayMorning = makeDate(year: 2026, month: 12, day: 14, hour: 9, calendar: cal)

        let events = [
            RiskEventSample(timestamp: fridayNight, weight: 2.0, triggers: ["Zmęczenie", "Późna pora"]),
            RiskEventSample(timestamp: fridayEvening, weight: 1.5, triggers: ["Stres", "Zmęczenie"]),
            RiskEventSample(timestamp: saturdayNight, weight: 1.0, triggers: ["Późna pora", "Samotność"]),
            RiskEventSample(timestamp: mondayMorning, weight: 1.0, triggers: ["Stres"])
        ]

        let checkIns = [
            CheckInSample(date: fridayNight, mood: 2, cravingStrength: 8, sleepHours: 5.5, sleepQuality: 2, triggers: ["Zmęczenie"]),
            CheckInSample(date: mondayMorning, mood: 4, cravingStrength: 2, sleepHours: 7.5, sleepQuality: 4, triggers: [])
        ]

        let report = engine.analyzeSamples(riskEvents: events, checkIns: checkIns, calendar: cal)

        XCTAssertEqual(report.topTriggers.first?.trigger, "Zmęczenie")
        XCTAssertEqual(report.topTriggers.first?.count, 3)
        XCTAssertEqual(report.highestRiskTimeOfDay, .night)
        XCTAssertEqual(report.highestRiskWeekday, .friday)
        XCTAssertEqual(report.averageMood ?? 0, 3.0, accuracy: 0.01)
        XCTAssertEqual(report.averageCraving ?? 0, 5.0, accuracy: 0.01)
        XCTAssertEqual(report.averageSleepHours ?? 0, 6.5, accuracy: 0.01)
    }

    func testEmptyInputReturnsSafeDefaultsWithoutNaN() {
        let report = engine.analyzeSamples(riskEvents: [], checkIns: [], calendar: warsawCalendar())

        XCTAssertTrue(report.topTriggers.isEmpty)
        XCTAssertNil(report.highestRiskTimeOfDay)
        XCTAssertNil(report.highestRiskWeekday)
        XCTAssertNil(report.averageMood)
        XCTAssertNil(report.averageCraving)
        XCTAssertNil(report.averageSleepHours)
        XCTAssertEqual(report.timeOfDayStats.count, 4)
        XCTAssertEqual(report.weekdayStats.count, 7)
    }

    func testAggregatesMultipleEntriesPerDayIntoDailyStatistics() {
        let cal = warsawCalendar()
        let day1Afternoon = makeDate(year: 2026, month: 12, day: 15, hour: 16, calendar: cal)
        let day1Night = makeDate(year: 2026, month: 12, day: 15, hour: 22, calendar: cal)
        let day2Morning = makeDate(year: 2026, month: 12, day: 16, hour: 9, calendar: cal)

        let entries = [
            DayEntrySample(timestamp: day1Afternoon, intensity: 0, mood: 4, sleepHours: 7.0, triggers: ["Nuda"]),
            DayEntrySample(timestamp: day1Night, intensity: 9, mood: 2, sleepHours: nil, triggers: ["Późna pora", "Stres"]),
            DayEntrySample(timestamp: day2Morning, intensity: 3, mood: 4, sleepHours: 8.0, triggers: [])
        ]

        let report = engine.analyzeDayEntries(riskEvents: [], dayEntries: entries, calendar: cal)

        XCTAssertEqual(report.totalLoggedDays, 2)
        XCTAssertEqual(report.totalCheckIns, 3)
        XCTAssertEqual(report.dailyStats.count, 2)

        let firstDay = report.dailyStats[0]
        XCTAssertEqual(firstDay.entryCount, 2)
        XCTAssertEqual(firstDay.averageIntensity, 4.5, accuracy: 0.01)
        XCTAssertEqual(firstDay.peakIntensity, 9)
        XCTAssertEqual(firstDay.minIntensity, 0)
        XCTAssertEqual(firstDay.latestEntryTimestamp, day1Night)
        XCTAssertEqual(firstDay.averageMood ?? 0, 3.0, accuracy: 0.01)
        XCTAssertEqual(firstDay.averageSleepHours ?? 0, 7.0, accuracy: 0.01)

        // Średnia dzienna: (4.5 + 3.0) / 2 = 3.75; średni szczyt: (9 + 3) / 2 = 6.0
        XCTAssertEqual(report.averageCraving ?? 0, 3.75, accuracy: 0.01)
        XCTAssertEqual(report.averageDailyPeakCraving ?? 0, 6.0, accuracy: 0.01)
        XCTAssertEqual(report.averageMood ?? 0, 3.5, accuracy: 0.01)
        XCTAssertEqual(report.averageSleepHours ?? 0, 7.5, accuracy: 0.01)
        XCTAssertEqual(report.highestRiskTimeOfDay, .night)
    }
}

final class DailyCheckInMigrationTests: XCTestCase {
    @MainActor
    func testMigratesLegacyDailyCheckInsWithoutDataLossAndIsIdempotent() throws {
        let schema = Schema([DailyCheckIn.self, DayEntry.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = ModelContext(container)

        let date1 = Date(timeIntervalSince1970: 1_700_000_000)
        let date2 = Date(timeIntervalSince1970: 1_700_086_400)
        let legacy1 = DailyCheckIn(
            date: date1,
            mood: 4,
            cravingStrength: 2,
            sleepHours: 7.5,
            sleepQuality: 4,
            triggers: ["Stres"],
            note: "Pierwszy zapis",
            createdAt: date1
        )
        let legacy2 = DailyCheckIn(
            date: date2,
            mood: 2,
            cravingStrength: 8,
            sleepHours: 5.5,
            sleepQuality: 2,
            triggers: ["Zmęczenie", "Późna pora"],
            note: "Trudniejszy wieczór",
            createdAt: date2
        )
        context.insert(legacy1)
        context.insert(legacy2)
        try context.save()

        let migratedCount = DailyCheckInMigrator.migrateIfNeeded(in: context)
        XCTAssertEqual(migratedCount, 2)

        let remainingLegacy = try context.fetch(FetchDescriptor<DailyCheckIn>())
        XCTAssertTrue(remainingLegacy.isEmpty)

        let entries = try context.fetch(FetchDescriptor<DayEntry>(sortBy: [SortDescriptor(\.timestamp)]))
        XCTAssertEqual(entries.count, 2)
        XCTAssertEqual(entries[0].timestamp, date1)
        XCTAssertEqual(entries[0].intensity, 2)
        XCTAssertEqual(entries[0].mood, 4)
        XCTAssertEqual(entries[0].sleepHours, 7.5)
        XCTAssertEqual(entries[0].sleepQuality, 4)
        XCTAssertEqual(entries[0].triggers, ["Stres"])
        XCTAssertEqual(entries[0].note, "Pierwszy zapis")
        XCTAssertEqual(entries[0].sourceCheckInID, legacy1.id)

        XCTAssertEqual(entries[1].timestamp, date2)
        XCTAssertEqual(entries[1].intensity, 8)
        XCTAssertEqual(entries[1].triggers, ["Zmęczenie", "Późna pora"])

        // Ponowne uruchomienie nie duplikuje wpisów
        let secondRun = DailyCheckInMigrator.migrateIfNeeded(in: context)
        XCTAssertEqual(secondRun, 0)
        XCTAssertEqual(try context.fetch(FetchDescriptor<DayEntry>()).count, 2)
    }

    func testIntensityScaleLabels() {
        XCTAssertEqual(CravingIntensityScale.label(for: 0), "Brak pociągu")
        XCTAssertEqual(CravingIntensityScale.label(for: 2), "Słaby")
        XCTAssertEqual(CravingIntensityScale.label(for: 5), "Umiarkowany")
        XCTAssertEqual(CravingIntensityScale.label(for: 8), "Silny")
        XCTAssertEqual(CravingIntensityScale.label(for: 10), "Bardzo silny")
    }
}

final class ContentBlockerAndExportTests: XCTestCase {
    func testDomainNormalizationAndValidation() throws {
        let builder = ContentBlockerRulesBuilder()

        XCTAssertEqual(try builder.normalizeDomain("https://www.Example.COM/path?x=1"), "example.com")
        XCTAssertEqual(try builder.normalizeDomain("  sub.domain.org:8443/ "), "sub.domain.org")

        XCTAssertThrowsError(try builder.normalizeDomain("   ")) { error in
            XCTAssertEqual(error as? DomainValidationError, .empty)
        }
        XCTAssertThrowsError(try builder.normalizeDomain("localhost")) { error in
            XCTAssertEqual(error as? DomainValidationError, .invalidFormat)
        }
        XCTAssertThrowsError(try builder.normalizeDomain("bad domain.com")) { error in
            XCTAssertEqual(error as? DomainValidationError, .invalidFormat)
        }
    }

    func testBuildJSONDataProducesValidSafariBlockerJSON() throws {
        let builder = ContentBlockerRulesBuilder()
        let data = try builder.buildJSONData(for: ["example.com", "https://www.example.com", "test.org"])

        let decoded = try JSONDecoder().decode([ContentBlockerRule].self, from: data)
        XCTAssertEqual(decoded.count, 2)
        XCTAssertEqual(decoded[0].action.type, "block")
        XCTAssertTrue(decoded[0].trigger.urlFilter.contains("example\\.com"))

        // Pusta lista daje bezpieczną regułę placeholderową
        let emptyData = try builder.buildJSONData(for: [])
        let emptyDecoded = try JSONDecoder().decode([ContentBlockerRule].self, from: emptyData)
        XCTAssertEqual(emptyDecoded.count, 1)
        XCTAssertTrue(emptyDecoded[0].trigger.urlFilter.contains("unbound\\.invalid"))
    }

    func testAppGroupResolverHandlesSideStoreResignedIdentifiers() {
        XCTAssertEqual(
            AppGroupResolver.baseAppBundleID(from: "com.unbound.app.ABC123XYZ.contentblocker"),
            "com.unbound.app.ABC123XYZ"
        )
        XCTAssertEqual(
            AppGroupResolver.baseAppBundleID(from: "com.unbound.app.ABC123XYZ.widget"),
            "com.unbound.app.ABC123XYZ"
        )
        XCTAssertEqual(
            AppGroupResolver.baseAppBundleID(from: "com.unbound.app"),
            "com.unbound.app"
        )
    }

    func testDataExportProducesDecodableISO8601JSON() throws {
        let manager = DataExportManager()
        let profile = RecoveryProfile(journeyStartDate: Date(timeIntervalSince1970: 1_700_000_000))
        let entryDate = Date(timeIntervalSince1970: 1_700_120_000)
        let payload = manager.makePayload(
            profile: profile,
            relapses: [RelapseEntry(timestamp: Date(timeIntervalSince1970: 1_700_100_000), triggers: ["Stres"], note: "test")],
            checkIns: [],
            dayEntries: [DayEntry(timestamp: entryDate, intensity: 6, note: "Wieczór", triggers: ["Nuda"])],
            urgeLogs: [],
            reasons: [PersonalReason(text: "Spokój")],
            activities: [],
            ifThenPlans: [],
            blockedDomains: [BlockedDomainEntry(domain: "example.com")]
        )
        let data = try manager.encodeJSON(payload)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(UnboundExportPayload.self, from: data)

        XCTAssertEqual(decoded.schemaVersion, 2)
        XCTAssertEqual(decoded.relapses.count, 1)
        XCTAssertEqual(decoded.dayEntries.count, 1)
        XCTAssertEqual(decoded.dayEntries.first?.intensity, 6)
        XCTAssertEqual(decoded.dayEntries.first?.note, "Wieczór")
        XCTAssertEqual(decoded.reasons.first?.text, "Spokój")
        XCTAssertEqual(decoded.blockedDomains.first?.domain, "example.com")
    }

    func testSharedWidgetSnapshotPreservesLatestEntry() throws {
        let now = Date(timeIntervalSince1970: 1_700_200_000)
        let snapshot = SharedWidgetSnapshot(
            currentStreakDays: 4,
            longestStreakDays: 10,
            totalCleanDays: 14,
            widgetLabel: "Postęp",
            updatedAt: now,
            latestEntryTimestamp: now,
            latestEntryIntensity: 3,
            latestEntryNote: "Spokojny dzień"
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(snapshot)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(SharedWidgetSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)
    }
}
