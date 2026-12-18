import XCTest
@testable import UnboundCore

final class StreakCalculatorTests: XCTestCase {
    private let calculator = StreakCalculator()

    private func warsawCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Warsaw")!
        calendar.locale = Locale(identifier: "pl_PL")
        return calendar
    }

    private func makeDate(
        year: Int,
        month: Int,
        day: Int,
        hour: Int = 12,
        minute: Int = 0,
        calendar: Calendar
    ) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return calendar.date(from: components)!
    }

    func testInitialDayHasZeroCompletedDaysAndPositiveDuration() {
        let cal = warsawCalendar()
        let start = makeDate(year: 2026, month: 5, day: 10, hour: 9, minute: 0, calendar: cal)
        let now = makeDate(year: 2026, month: 5, day: 10, hour: 15, minute: 30, calendar: cal)

        let summary = calculator.calculate(journeyStartDate: start, relapseDates: [], now: now, calendar: cal)

        XCTAssertEqual(summary.currentStreakDays, 0)
        XCTAssertEqual(summary.longestStreakDays, 0)
        XCTAssertEqual(summary.totalCleanDays, 0)
        XCTAssertEqual(summary.totalRelapses, 0)
        XCTAssertFalse(summary.hadRelapseToday)
        XCTAssertEqual(summary.currentStreakDuration, 6.5 * 3600, accuracy: 1.0)
    }

    func testRelapsePreservesLongestStreakAndTotalCleanDays() {
        let cal = warsawCalendar()
        let start = makeDate(year: 2026, month: 6, day: 1, hour: 8, calendar: cal)
        // Dni 1..10 czyste (10 dni), nawrót 11 czerwca, potem dni 12..16 czyste (5 dni), teraz 17 czerwca
        let relapse = makeDate(year: 2026, month: 6, day: 11, hour: 23, minute: 15, calendar: cal)
        let now = makeDate(year: 2026, month: 6, day: 17, hour: 10, calendar: cal)

        let summary = calculator.calculate(journeyStartDate: start, relapseDates: [relapse], now: now, calendar: cal)

        XCTAssertEqual(summary.currentStreakDays, 5)
        XCTAssertEqual(summary.longestStreakDays, 10)
        XCTAssertEqual(summary.totalCleanDays, 15)
        XCTAssertEqual(summary.totalRelapses, 1)
        XCTAssertFalse(summary.hadRelapseToday)
    }

    func testMultipleRelapsesOnSameDayCountAsOneRelapseDay() {
        let cal = warsawCalendar()
        let start = makeDate(year: 2026, month: 7, day: 1, hour: 9, calendar: cal)
        let r1 = makeDate(year: 2026, month: 7, day: 4, hour: 11, calendar: cal)
        let r2 = makeDate(year: 2026, month: 7, day: 4, hour: 22, calendar: cal)
        let now = makeDate(year: 2026, month: 7, day: 6, hour: 14, calendar: cal)

        let summary = calculator.calculate(journeyStartDate: start, relapseDates: [r1, r2], now: now, calendar: cal)

        // Dni 1, 2, 3 (3 czyste), dzień 4 (nawrót), dzień 5 (1 czysty), dzień 6 (dzisiaj w toku)
        XCTAssertEqual(summary.currentStreakDays, 1)
        XCTAssertEqual(summary.longestStreakDays, 3)
        XCTAssertEqual(summary.totalCleanDays, 4)
        XCTAssertEqual(summary.totalRelapses, 2)
    }

    func testRelapseTodaySetsCurrentStreakToZeroButKeepsHistory() {
        let cal = warsawCalendar()
        let start = makeDate(year: 2026, month: 8, day: 1, hour: 8, calendar: cal)
        let relapseToday = makeDate(year: 2026, month: 8, day: 8, hour: 13, calendar: cal)
        let now = makeDate(year: 2026, month: 8, day: 8, hour: 18, calendar: cal)

        let summary = calculator.calculate(journeyStartDate: start, relapseDates: [relapseToday], now: now, calendar: cal)

        XCTAssertTrue(summary.hadRelapseToday)
        XCTAssertEqual(summary.currentStreakDays, 0)
        XCTAssertEqual(summary.longestStreakDays, 7)
        XCTAssertEqual(summary.totalCleanDays, 7)
        XCTAssertEqual(summary.currentStreakDuration, 5 * 3600, accuracy: 1.0)
    }

    func testDSTSpringForwardHandles23HourDayCorrectly() {
        let cal = warsawCalendar()
        // W Polsce zmiana czasu na letni w 2026: niedziela 29 marca (doba ma 23h)
        let start = makeDate(year: 2026, month: 3, day: 28, hour: 10, calendar: cal)
        let now = makeDate(year: 2026, month: 3, day: 30, hour: 10, calendar: cal)

        // Różnica w sekundach to 47h (< 48h!), ale kalendarzowo minęły dokładnie 2 pełne dni (28 i 29 marca)
        let summary = calculator.calculate(journeyStartDate: start, relapseDates: [], now: now, calendar: cal)

        XCTAssertEqual(summary.currentStreakDays, 2)
        XCTAssertEqual(summary.totalCleanDays, 2)
    }

    func testDSTFallBackHandles25HourDayCorrectly() {
        let cal = warsawCalendar()
        // Zmiana czasu na zimowy w 2026: niedziela 25 października (doba ma 25h)
        let start = makeDate(year: 2026, month: 10, day: 24, hour: 20, calendar: cal)
        let now = makeDate(year: 2026, month: 10, day: 26, hour: 8, calendar: cal)

        // Różnica czasu wynosi zaledwie 37 godzin, ale kalendarzowo to 24 i 25 października -> 2 dni
        let summary = calculator.calculate(journeyStartDate: start, relapseDates: [], now: now, calendar: cal)

        XCTAssertEqual(summary.currentStreakDays, 2)
        XCTAssertEqual(summary.totalCleanDays, 2)
    }

    func testTimezoneTravelProducesConsistentCalendarDaysInActiveTimezone() {
        let warsawCal = warsawCalendar()
        var tokyoCal = Calendar(identifier: .gregorian)
        tokyoCal.timeZone = TimeZone(identifier: "Asia/Tokyo")!

        // Start 1 maja o 22:00 czasu warszawskiego (w Tokio jest już 2 maja 05:00!)
        let start = makeDate(year: 2026, month: 5, day: 1, hour: 22, calendar: warsawCal)
        // Teraz: 3 maja o 10:00 w Tokio (= 3 maja 03:00 w Warszawie)
        let now = makeDate(year: 2026, month: 5, day: 3, hour: 10, calendar: tokyoCal)

        let summaryWarsaw = calculator.calculate(journeyStartDate: start, relapseDates: [], now: now, calendar: warsawCal)
        let summaryTokyo = calculator.calculate(journeyStartDate: start, relapseDates: [], now: now, calendar: tokyoCal)

        // W Warszawie start 1 maja, dziś 3 maja -> 2 dni (1 i 2 maja)
        XCTAssertEqual(summaryWarsaw.currentStreakDays, 2)
        // W Tokio start był już 2 maja, dziś 3 maja -> 1 dzień (2 maja)
        XCTAssertEqual(summaryTokyo.currentStreakDays, 1)
    }

    func testMonthDaysAssignsCorrectStatuses() {
        let cal = warsawCalendar()
        let start = makeDate(year: 2026, month: 4, day: 5, hour: 9, calendar: cal)
        let relapse = makeDate(year: 2026, month: 4, day: 7, hour: 21, calendar: cal)
        let checkIn = makeDate(year: 2026, month: 4, day: 8, hour: 20, calendar: cal)
        let now = makeDate(year: 2026, month: 4, day: 10, hour: 12, calendar: cal)

        let days = calculator.monthDays(
            for: now,
            journeyStartDate: start,
            relapseDates: [relapse],
            checkInDates: [checkIn],
            now: now,
            calendar: cal
        )

        XCTAssertEqual(days.count, 30)
        XCTAssertEqual(days[0].status, .beforeJourney) // 1 kwietnia
        XCTAssertEqual(days[4].status, .clean)         // 5 kwietnia
        XCTAssertEqual(days[6].status, .relapse)       // 7 kwietnia
        XCTAssertEqual(days[7].hasCheckIn, true)       // 8 kwietnia
        XCTAssertEqual(days[9].status, .inProgressToday) // 10 kwietnia
        XCTAssertEqual(days[10].status, .future)       // 11 kwietnia
    }
}
