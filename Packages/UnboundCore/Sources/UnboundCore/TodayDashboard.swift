import Foundation

public enum TodayDayStatus: String, Sendable, Equatable {
    case clean
    case relapse
    case noData
    case today
}

public struct TodayDayMark: Sendable, Equatable, Identifiable {
    public let date: Date
    public let status: TodayDayStatus

    public var id: Date { date }

    public init(date: Date, status: TodayDayStatus) {
        self.date = date
        self.status = status
    }
}

public struct TodayLogInput: Sendable, Equatable {
    public let id: UUID
    public let timestamp: Date
    public let isRelapse: Bool
    public let intensity: Int?
    public let triggers: [String]

    public init(
        id: UUID,
        timestamp: Date,
        isRelapse: Bool,
        intensity: Int?,
        triggers: [String]
    ) {
        self.id = id
        self.timestamp = timestamp
        self.isRelapse = isRelapse
        self.intensity = intensity
        self.triggers = triggers
    }
}

public struct TodayPlanInput: Sendable, Equatable {
    public let triggerCondition: String
    public let actionPlan: String
    public let isActive: Bool

    public init(triggerCondition: String, actionPlan: String, isActive: Bool) {
        self.triggerCondition = triggerCondition
        self.actionPlan = actionPlan
        self.isActive = isActive
    }
}

public struct TodayVisibleEntry: Sendable, Equatable, Identifiable {
    public let id: UUID
    public let timestamp: Date
    public let isRelapse: Bool
    public let intensity: Int?
    public let triggers: [String]

    public init(
        id: UUID,
        timestamp: Date,
        isRelapse: Bool,
        intensity: Int?,
        triggers: [String]
    ) {
        self.id = id
        self.timestamp = timestamp
        self.isRelapse = isRelapse
        self.intensity = intensity
        self.triggers = triggers
    }
}

public struct TodayScreenContent: Sendable, Equatable {
    public let streakDays: Int
    public let showsStreakCount: Bool
    public let marks: [TodayDayMark]
    public let plan: TodayPlanInput?
    public let insight: String?
    public let entries: [TodayVisibleEntry]

    public init(
        streakDays: Int,
        showsStreakCount: Bool,
        marks: [TodayDayMark],
        plan: TodayPlanInput?,
        insight: String?,
        entries: [TodayVisibleEntry]
    ) {
        self.streakDays = streakDays
        self.showsStreakCount = showsStreakCount
        self.marks = marks
        self.plan = plan
        self.insight = insight
        self.entries = entries
    }
}

public enum TodayDayFilter {
    /// Widoczny wpis dnia mieści się w [początek lokalnego dnia, `now`].
    ///
    /// `Calendar.isDateInToday` przepuszcza godzinę późniejszą niż teraz, jeśli data
    /// kalendarzowa jest dzisiejsza. Date picker z zakresem `...Date()` utrwala górną
    /// granicę z chwili odświeżenia widoku i przy dacie oraz godzinie potrafi zostawić
    /// 20:51 na dzisiejszej dacie, gdy zegar wskazuje 07:32. Taki zapis ląduje na osi.
    /// Okno 24 h i północ UTC wciągają też wczorajsze 20:51 po zmianie strefy.
    public static func isVisibleToday(_ date: Date, now: Date, calendar: Calendar) -> Bool {
        let start = calendar.startOfDay(for: now)
        return date >= start && date <= now
    }

    public static func clampedToNow(_ date: Date, now: Date) -> Date {
        min(date, now)
    }
}

public enum TodayStreakMarks {
    public static func marks(
        journeyStartDate: Date,
        relapseDates: [Date],
        now: Date,
        calendar: Calendar,
        length: Int = 14
    ) -> [TodayDayMark] {
        let count = max(length, 1)
        let today = calendar.startOfDay(for: now)
        let effectiveStart = min(journeyStartDate, now)
        let startDay = calendar.startOfDay(for: effectiveStart)
        let relapseDays = Set(relapseDates.filter { $0 <= now }.map { calendar.startOfDay(for: $0) })

        var result: [TodayDayMark] = []
        result.reserveCapacity(count)

        for offset in stride(from: -(count - 1), through: 0, by: 1) {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            let status: TodayDayStatus
            if relapseDays.contains(day) {
                status = .relapse
            } else if day < startDay {
                status = .noData
            } else if day == today {
                status = .today
            } else {
                status = .clean
            }
            result.append(TodayDayMark(date: day, status: status))
        }

        return result
    }
}

public enum TodayPlanSelector {
    public static func select(
        plans: [TodayPlanInput],
        lastTriggers: [String],
        hour: Int
    ) -> TodayPlanInput? {
        let active = plans.filter(\.isActive)
        guard let first = active.first else { return nil }

        let triggers = lastTriggers
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if !triggers.isEmpty, let match = active.first(where: { matchesTrigger($0.triggerCondition, triggers: triggers) }) {
            return match
        }
        if let match = active.first(where: { matchesHour($0.triggerCondition, hour: hour) }) {
            return match
        }
        return first
    }

    public static func lastTriggers(from logs: [TodayLogInput], now: Date) -> [String] {
        logs
            .filter { $0.timestamp <= now && !$0.triggers.isEmpty }
            .max(by: { $0.timestamp < $1.timestamp })?
            .triggers ?? []
    }

    private static func matchesTrigger(_ condition: String, triggers: [String]) -> Bool {
        let normCondition = normalize(condition)
        let conditionTokens = tokens(normCondition)
        for trigger in triggers {
            let normTrigger = normalize(trigger)
            if normTrigger.count >= 3, normCondition.contains(normTrigger) || normTrigger.contains(normCondition) {
                return true
            }
            for token in tokens(normTrigger) where token.count >= 4 {
                if normCondition.contains(token) { return true }
                for other in conditionTokens where other.count >= 4 && sharedPrefixLength(token, other) >= 3 {
                    return true
                }
            }
        }
        return false
    }

    private static func matchesHour(_ condition: String, hour: Int) -> Bool {
        let text = normalize(condition)
        let keys: [String]
        switch hour {
        case 22...23, 0..<6:
            keys = ["22", "23", "noc", "pozn", "bezsen"]
        case 18..<22:
            keys = ["wieczor", "po pracy"]
        case 12..<18:
            keys = ["popolud"]
        case 6..<12:
            keys = ["rano", "porank"]
        default:
            keys = []
        }
        return keys.contains { text.contains($0) }
    }

    private static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "pl_PL"))
            .lowercased()
    }

    private static func tokens(_ text: String) -> [String] {
        text.split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    private static func sharedPrefixLength(_ lhs: String, _ rhs: String) -> Int {
        var count = 0
        for (left, right) in zip(lhs, rhs) {
            if left != right { break }
            count += 1
        }
        return count
    }
}

public enum TodayInsightEvaluator {
    public static let minimumSample = 5
    public static let minimumGroup = 4

    /// Ostatnie 30 dni kalendarzowych łącznie z dniem `now` (od początku dnia −29).
    public static func evaluate(logs: [TodayLogInput], now: Date, calendar: Calendar) -> String? {
        let sample = logsInWindow(logs, now: now, calendar: calendar)
        guard sample.count >= minimumSample else { return nil }

        var candidates: [Candidate] = []

        let relapses = sample.filter(\.isRelapse)
        if relapses.count >= minimumGroup {
            let afterEvening = relapses.filter { calendar.component(.hour, from: $0.timestamp) >= 20 }.count
            if isClear(matching: afterEvening, group: relapses.count) {
                candidates.append(
                    Candidate(
                        shareNumerator: afterEvening,
                        shareDenominator: relapses.count,
                        priority: 0,
                        text: "\(afterEvening) z \(relapses.count) potknięć po 20:00"
                    )
                )
            }
        }

        var triggerCounts: [String: Int] = [:]
        for log in sample {
            var seen = Set<String>()
            for trigger in log.triggers {
                let key = trigger.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !key.isEmpty else { continue }
                let folded = key.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "pl_PL")).lowercased()
                if seen.insert(folded).inserted {
                    triggerCounts[key, default: 0] += 1
                }
            }
        }

        if let best = triggerCounts.max(by: { lhs, rhs in
            if lhs.value != rhs.value { return lhs.value < rhs.value }
            return lhs.key > rhs.key
        }), best.value >= minimumGroup, isClear(matching: best.value, group: sample.count) {
            candidates.append(
                Candidate(
                    shareNumerator: best.value,
                    shareDenominator: sample.count,
                    priority: 1,
                    text: "\(best.value) z \(sample.count) wpisów: \(best.key)"
                )
            )
        }

        return candidates.max(by: { lhs, rhs in
            let left = lhs.shareNumerator * rhs.shareDenominator
            let right = rhs.shareNumerator * lhs.shareDenominator
            if left != right { return left < right }
            if lhs.shareNumerator != rhs.shareNumerator { return lhs.shareNumerator < rhs.shareNumerator }
            return lhs.priority > rhs.priority
        })?.text
    }

    public static func logsInWindow(_ logs: [TodayLogInput], now: Date, calendar: Calendar) -> [TodayLogInput] {
        let today = calendar.startOfDay(for: now)
        guard let start = calendar.date(byAdding: .day, value: -(30 - 1), to: today) else { return [] }
        return logs.filter { $0.timestamp >= start && $0.timestamp <= now }
    }

    private static func isClear(matching: Int, group: Int) -> Bool {
        group >= minimumGroup && matching * 4 >= group * 3
    }

    private struct Candidate {
        let shareNumerator: Int
        let shareDenominator: Int
        let priority: Int
        let text: String
    }
}

public enum TodayScreenBuilder {
    public static func make(
        journeyStartDate: Date,
        logs: [TodayLogInput],
        plans: [TodayPlanInput],
        now: Date,
        calendar: Calendar
    ) -> TodayScreenContent {
        let relapseDates = logs.filter(\.isRelapse).map(\.timestamp)
        let summary = StreakCalculator().calculate(
            journeyStartDate: journeyStartDate,
            relapseDates: relapseDates,
            now: now,
            calendar: calendar
        )
        let marks = TodayStreakMarks.marks(
            journeyStartDate: journeyStartDate,
            relapseDates: relapseDates,
            now: now,
            calendar: calendar
        )
        let triggers = TodayPlanSelector.lastTriggers(from: logs, now: now)
        let hour = calendar.component(.hour, from: now)
        let plan = TodayPlanSelector.select(plans: plans, lastTriggers: triggers, hour: hour)
        let insight = TodayInsightEvaluator.evaluate(logs: logs, now: now, calendar: calendar)
        let entries = logs
            .filter { TodayDayFilter.isVisibleToday($0.timestamp, now: now, calendar: calendar) }
            .sorted { $0.timestamp < $1.timestamp }
            .map {
                TodayVisibleEntry(
                    id: $0.id,
                    timestamp: $0.timestamp,
                    isRelapse: $0.isRelapse,
                    intensity: $0.intensity,
                    triggers: $0.triggers
                )
            }

        return TodayScreenContent(
            streakDays: summary.currentStreakDays,
            showsStreakCount: summary.currentStreakDays > 0,
            marks: marks,
            plan: plan,
            insight: insight,
            entries: entries
        )
    }
}
