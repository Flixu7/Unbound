import XCTest
@testable import UnboundCore

final class TodayDashboardTests: XCTestCase {
    private func warsawCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Warsaw")!
        calendar.locale = Locale(identifier: "pl_PL")
        return calendar
    }

    private func date(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ hour: Int,
        _ minute: Int = 0,
        _ second: Int = 0,
        calendar: Calendar
    ) -> Date {
        calendar.date(from: DateComponents(
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute,
            second: second
        ))!
    }

    private func log(
        _ timestamp: Date,
        relapse: Bool = false,
        intensity: Int? = nil,
        triggers: [String] = []
    ) -> TodayLogInput {
        TodayLogInput(
            id: UUID(),
            timestamp: timestamp,
            isRelapse: relapse,
            intensity: intensity,
            triggers: triggers
        )
    }

    func testEveningEntryDoesNotAppearOnTodayAxisAt0732() {
        let cal = warsawCalendar()
        let now = date(2026, 12, 17, 7, 32, calendar: cal)
        let yesterdayEvening = date(2026, 12, 16, 20, 51, calendar: cal)
        let futureSameDay = date(2026, 12, 17, 20, 51, calendar: cal)
        let earlierToday = date(2026, 12, 17, 7, 0, calendar: cal)
        let midnight = date(2026, 12, 17, 0, 0, calendar: cal)

        XCTAssertFalse(TodayDayFilter.isVisibleToday(yesterdayEvening, now: now, calendar: cal))
        XCTAssertFalse(TodayDayFilter.isVisibleToday(futureSameDay, now: now, calendar: cal))
        XCTAssertTrue(TodayDayFilter.isVisibleToday(earlierToday, now: now, calendar: cal))
        XCTAssertTrue(TodayDayFilter.isVisibleToday(midnight, now: now, calendar: cal))
        XCTAssertTrue(TodayDayFilter.isVisibleToday(now, now: now, calendar: cal))

        let clamped = TodayDayFilter.clampedToNow(futureSameDay, now: now)
        XCTAssertEqual(clamped, now)
        XCTAssertEqual(TodayDayFilter.clampedToNow(yesterdayEvening, now: now), yesterdayEvening)
    }

    func testMidnightBoundaryKeepsPreviousEveningOut() {
        let cal = warsawCalendar()
        let midnight = date(2026, 12, 17, 0, 0, calendar: cal)
        let justBefore = date(2026, 12, 16, 23, 59, 59, calendar: cal)

        XCTAssertFalse(TodayDayFilter.isVisibleToday(justBefore, now: midnight, calendar: cal))
        XCTAssertTrue(TodayDayFilter.isVisibleToday(midnight, now: midnight, calendar: cal))
    }

    func testDSTDoesNotPullPreviousEveningIntoToday() {
        let cal = warsawCalendar()

        let afterSpring = date(2026, 3, 30, 7, 32, calendar: cal)
        XCTAssertFalse(TodayDayFilter.isVisibleToday(date(2026, 3, 29, 20, 51, calendar: cal), now: afterSpring, calendar: cal))
        XCTAssertTrue(TodayDayFilter.isVisibleToday(date(2026, 3, 30, 7, 0, calendar: cal), now: afterSpring, calendar: cal))
        XCTAssertFalse(TodayDayFilter.isVisibleToday(date(2026, 3, 30, 20, 51, calendar: cal), now: afterSpring, calendar: cal))

        let afterFall = date(2026, 10, 26, 7, 32, calendar: cal)
        XCTAssertFalse(TodayDayFilter.isVisibleToday(date(2026, 10, 25, 20, 51, calendar: cal), now: afterFall, calendar: cal))
        XCTAssertFalse(TodayDayFilter.isVisibleToday(date(2026, 10, 24, 20, 51, calendar: cal), now: afterFall, calendar: cal))
        XCTAssertTrue(TodayDayFilter.isVisibleToday(date(2026, 10, 26, 1, 30, calendar: cal), now: afterFall, calendar: cal))
    }

    func testTimezoneUsesTheCalendarNotUTC() {
        var losAngeles = Calendar(identifier: .gregorian)
        losAngeles.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!

        let now = date(2026, 12, 17, 7, 32, calendar: losAngeles)
        let previousEvening = date(2026, 12, 16, 20, 51, calendar: losAngeles)

        XCTAssertFalse(TodayDayFilter.isVisibleToday(previousEvening, now: now, calendar: losAngeles))
        XCTAssertTrue(TodayDayFilter.isVisibleToday(previousEvening, now: now, calendar: utc))
    }

    func testStreakCountAndMarksFor47DaysAndZeroAfterRelapse() {
        let cal = warsawCalendar()
        let now = date(2026, 6, 17, 12, calendar: cal)
        let start = cal.date(byAdding: .day, value: -47, to: cal.startOfDay(for: now))!

        let longRun = TodayScreenBuilder.make(
            journeyStartDate: start,
            logs: [],
            plans: [],
            now: now,
            calendar: cal
        )
        XCTAssertEqual(longRun.streakDays, 47)
        XCTAssertTrue(longRun.showsStreakCount)
        XCTAssertEqual(longRun.marks.count, 14)
        XCTAssertEqual(longRun.marks.dropLast().map(\.status), Array(repeating: TodayDayStatus.clean, count: 13))
        XCTAssertEqual(longRun.marks.last?.status, .today)

        let relapse = log(now, relapse: true, triggers: ["Stres"])
        let reset = TodayScreenBuilder.make(
            journeyStartDate: start,
            logs: [relapse],
            plans: [],
            now: now,
            calendar: cal
        )
        XCTAssertEqual(reset.streakDays, 0)
        XCTAssertFalse(reset.showsStreakCount)
        XCTAssertEqual(reset.marks.last?.status, .relapse)

        let fresh = TodayScreenBuilder.make(
            journeyStartDate: now,
            logs: [],
            plans: [],
            now: now,
            calendar: cal
        )
        XCTAssertEqual(fresh.streakDays, 0)
        XCTAssertFalse(fresh.showsStreakCount)
        XCTAssertEqual(fresh.marks.dropLast().map(\.status), Array(repeating: TodayDayStatus.noData, count: 13))
        XCTAssertEqual(fresh.marks.last?.status, .today)
    }

    func testDSTMarkSpanStaysFourteenDistinctDays() {
        let cal = warsawCalendar()
        let now = date(2026, 10, 26, 7, 32, calendar: cal)
        let start = date(2026, 9, 1, 8, calendar: cal)
        let marks = TodayStreakMarks.marks(
            journeyStartDate: start,
            relapseDates: [],
            now: now,
            calendar: cal
        )
        XCTAssertEqual(marks.count, 14)
        XCTAssertEqual(Set(marks.map(\.date)).count, 14)
        XCTAssertEqual(marks.last?.date, cal.startOfDay(for: now))
        let expectedFirst = cal.date(byAdding: .day, value: -13, to: cal.startOfDay(for: now))
        XCTAssertEqual(marks.first?.date, expectedFirst)
    }

    func testPlanSelectionPrefersLastTriggerThenTimeThenFirstActive() {
        let night = TodayPlanInput(
            triggerCondition: "jest po 22:30 i czuję zmęczenie lub nudę",
            actionPlan: "odkładam telefon",
            isActive: true
        )
        let social = TodayPlanInput(
            triggerCondition: "łapię się na bezmyślnym przewijaniu social mediów",
            actionPlan: "zamykam aplikację",
            isActive: true
        )
        let stress = TodayPlanInput(
            triggerCondition: "pojawia się silny stres po pracy lub konflikcie",
            actionPlan: "włączam timer",
            isActive: true
        )
        let alone = TodayPlanInput(
            triggerCondition: "jestem sam w mieszkaniu i rośnie napięcie",
            actionPlan: "wychodzę na zewnątrz",
            isActive: true
        )
        let plans = [night, social, stress, alone]

        XCTAssertEqual(
            TodayPlanSelector.select(plans: plans, lastTriggers: ["Stres"], hour: 9)?.actionPlan,
            "włączam timer"
        )
        XCTAssertEqual(
            TodayPlanSelector.select(plans: plans, lastTriggers: ["Nuda"], hour: 9)?.actionPlan,
            "odkładam telefon"
        )
        XCTAssertEqual(
            TodayPlanSelector.select(plans: plans, lastTriggers: [], hour: 23)?.actionPlan,
            "odkładam telefon"
        )
        XCTAssertEqual(
            TodayPlanSelector.select(plans: plans, lastTriggers: [], hour: 19)?.actionPlan,
            "włączam timer"
        )
        XCTAssertEqual(
            TodayPlanSelector.select(plans: plans, lastTriggers: [], hour: 15)?.actionPlan,
            "odkładam telefon"
        )

        let inactiveStress = TodayPlanInput(
            triggerCondition: stress.triggerCondition,
            actionPlan: stress.actionPlan,
            isActive: false
        )
        XCTAssertEqual(
            TodayPlanSelector.select(plans: [inactiveStress, social], lastTriggers: ["Stres"], hour: 9)?.actionPlan,
            "zamykam aplikację"
        )
        XCTAssertNil(TodayPlanSelector.select(plans: [inactiveStress], lastTriggers: ["Stres"], hour: 23))
    }

    func testInsightThresholdsWindowAndEveningPattern() {
        let cal = warsawCalendar()
        let now = date(2026, 12, 17, 7, 32, calendar: cal)

        func relapse(day: Int, hour: Int) -> TodayLogInput {
            log(date(2026, 12, day, hour, calendar: cal), relapse: true)
        }

        let fourRelapses = [
            relapse(day: 14, hour: 21),
            relapse(day: 15, hour: 22),
            relapse(day: 16, hour: 20),
            relapse(day: 16, hour: 18)
        ]
        XCTAssertNil(TodayInsightEvaluator.evaluate(logs: fourRelapses, now: now, calendar: cal))

        let withFifth = fourRelapses + [log(date(2026, 12, 17, 7, calendar: cal), intensity: 2)]
        XCTAssertEqual(
            TodayInsightEvaluator.evaluate(logs: withFifth, now: now, calendar: cal),
            "3 z 4 potknięć po 20:00"
        )

        let weak = [
            relapse(day: 14, hour: 21),
            relapse(day: 15, hour: 12),
            relapse(day: 16, hour: 20),
            relapse(day: 16, hour: 11),
            log(date(2026, 12, 17, 7, calendar: cal), intensity: 1)
        ]
        XCTAssertNil(TodayInsightEvaluator.evaluate(logs: weak, now: now, calendar: cal))

        let stressed = (0..<4).map { index in
            log(date(2026, 12, 13 + index, 12, calendar: cal), intensity: 4, triggers: ["Stres"])
        } + [log(date(2026, 12, 17, 7, calendar: cal), intensity: 1, triggers: ["Nuda"])]
        XCTAssertEqual(
            TodayInsightEvaluator.evaluate(logs: stressed, now: now, calendar: cal),
            "4 z 5 wpisów: Stres"
        )

        let old = log(date(2026, 11, 1, 21, calendar: cal), relapse: true)
        XCTAssertNil(TodayInsightEvaluator.evaluate(logs: fourRelapses + [old], now: now, calendar: cal))

        let future = log(date(2026, 12, 17, 20, 51, calendar: cal), relapse: true)
        XCTAssertNil(TodayInsightEvaluator.evaluate(logs: fourRelapses + [future], now: now, calendar: cal))

        let onWindowStart = log(date(2026, 11, 18, 8, calendar: cal), intensity: 3, triggers: ["Stres"])
        let windowSample = [
            onWindowStart,
            log(date(2026, 12, 1, 12, calendar: cal), intensity: 3, triggers: ["Stres"]),
            log(date(2026, 12, 8, 12, calendar: cal), intensity: 3, triggers: ["Stres"]),
            log(date(2026, 12, 14, 12, calendar: cal), intensity: 3, triggers: ["Stres"]),
            log(date(2026, 12, 17, 7, calendar: cal), intensity: 1)
        ]
        XCTAssertEqual(
            TodayInsightEvaluator.evaluate(logs: windowSample, now: now, calendar: cal),
            "4 z 5 wpisów: Stres"
        )

        let beforeWindow = log(date(2026, 11, 17, 23, calendar: cal), intensity: 9, triggers: ["Stres"])
        let dropped = [
            beforeWindow,
            log(date(2026, 12, 10, 12, calendar: cal), intensity: 3, triggers: ["Stres"]),
            log(date(2026, 12, 11, 12, calendar: cal), intensity: 3, triggers: ["Stres"]),
            log(date(2026, 12, 12, 12, calendar: cal), intensity: 3, triggers: ["Stres"]),
            log(date(2026, 12, 17, 7, calendar: cal), intensity: 1)
        ]
        XCTAssertNil(TodayInsightEvaluator.evaluate(logs: dropped, now: now, calendar: cal))
    }

    func testScreenHidesFutureAndYesterdayFromTodayList() {
        let cal = warsawCalendar()
        let now = date(2026, 12, 17, 7, 32, calendar: cal)
        let logs = [
            log(date(2026, 12, 16, 20, 51, calendar: cal), intensity: 6, triggers: ["Nuda"]),
            log(date(2026, 12, 17, 20, 51, calendar: cal), intensity: 8),
            log(date(2026, 12, 17, 6, 40, calendar: cal), intensity: 2, triggers: ["Stres"])
        ]
        let screen = TodayScreenBuilder.make(
            journeyStartDate: date(2026, 12, 1, 8, calendar: cal),
            logs: logs,
            plans: [],
            now: now,
            calendar: cal
        )
        XCTAssertEqual(screen.entries.map(\.timestamp), [date(2026, 12, 17, 6, 40, calendar: cal)])
    }
}
