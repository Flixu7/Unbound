import Foundation

public enum CalendarDayStatus: String, Sendable, Equatable, Codable {
    case beforeJourney
    case clean
    case inProgressToday
    case relapse
    case future
}

public struct StreakSummary: Sendable, Equatable {
    /// Liczba pełnych dni w aktualnej serii od startu lub od dnia ostatniego nawrotu.
    public let currentStreakDays: Int
    /// Najdłuższa historyczna seria czystych dni (zachowywana mimo nawrotów).
    public let longestStreakDays: Int
    /// Łączna liczba ukończonych czystych dni od początku podróży (nie jest kasowana przez nawroty).
    public let totalCleanDays: Int
    /// Łączna liczba odnotowanych nawrotów od początku podróży.
    public let totalRelapses: Int
    /// Czas trwania bieżącej serii w sekundach (od momentu startu lub ostatniego nawrotu do `now`).
    public let currentStreakDuration: TimeInterval
    /// Data początku bieżącej serii (start podróży lub czas ostatniego nawrotu).
    public let currentStreakStartDate: Date
    /// Czy w dniu dzisiejszym odnotowano nawrót.
    public let hadRelapseToday: Bool
    /// Czy to pierwszy dzień od rozpoczęcia (lub od ostatniego nawrotu).
    public let isFirstDayOfStreak: Bool

    public init(
        currentStreakDays: Int,
        longestStreakDays: Int,
        totalCleanDays: Int,
        totalRelapses: Int,
        currentStreakDuration: TimeInterval,
        currentStreakStartDate: Date,
        hadRelapseToday: Bool,
        isFirstDayOfStreak: Bool
    ) {
        self.currentStreakDays = currentStreakDays
        self.longestStreakDays = longestStreakDays
        self.totalCleanDays = totalCleanDays
        self.totalRelapses = totalRelapses
        self.currentStreakDuration = currentStreakDuration
        self.currentStreakStartDate = currentStreakStartDate
        self.hadRelapseToday = hadRelapseToday
        self.isFirstDayOfStreak = isFirstDayOfStreak
    }
}

public struct CalendarDayInfo: Sendable, Identifiable, Equatable {
    public let date: Date
    public let dayNumber: Int
    public let status: CalendarDayStatus
    public let relapseCount: Int
    public let hasCheckIn: Bool

    public var id: Date { date }

    public init(
        date: Date,
        dayNumber: Int,
        status: CalendarDayStatus,
        relapseCount: Int,
        hasCheckIn: Bool
    ) {
        self.date = date
        self.dayNumber = dayNumber
        self.status = status
        self.relapseCount = relapseCount
        self.hasCheckIn = hasCheckIn
    }
}

public struct StreakCalculator {
    public init() {}

    /// Wylicza podsumowanie serii i czystych dni w oparciu o podany kalendarz i strefę czasową.
    /// Używa wyłącznie operacji kalendarzowych (`startOfDay`, `date(byAdding: .day)`),
    /// dzięki czemu jest odporny na zmiany czasu (DST) i zmiany stref czasowych.
    public func calculate(
        journeyStartDate: Date,
        relapseDates: [Date],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> StreakSummary {
        let effectiveStart = min(journeyStartDate, now)
        let startDay = calendar.startOfDay(for: effectiveStart)
        let today = calendar.startOfDay(for: now)

        let relevantRelapses = relapseDates.filter { $0 >= startDay && $0 <= now }
        let relapseDays: Set<Date> = Set(relevantRelapses.map { calendar.startOfDay(for: $0) })
        let hadRelapseToday = relapseDays.contains(today)

        var runningStreak = 0
        var longestStreak = 0
        var totalCleanDays = 0

        var cursor = startDay
        while cursor < today {
            if relapseDays.contains(cursor) {
                longestStreak = max(longestStreak, runningStreak)
                runningStreak = 0
            } else {
                runningStreak += 1
                totalCleanDays += 1
                longestStreak = max(longestStreak, runningStreak)
            }

            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else {
                break
            }
            cursor = next
        }

        let currentStreakDays = hadRelapseToday ? 0 : runningStreak
        longestStreak = max(longestStreak, currentStreakDays)

        let lastRelapse = relevantRelapses.max()
        let streakStartMoment: Date
        if let lastRelapse {
            streakStartMoment = max(lastRelapse, effectiveStart)
        } else {
            streakStartMoment = effectiveStart
        }

        let duration = max(0, now.timeIntervalSince(streakStartMoment))

        return StreakSummary(
            currentStreakDays: currentStreakDays,
            longestStreakDays: longestStreak,
            totalCleanDays: totalCleanDays,
            totalRelapses: relevantRelapses.count,
            currentStreakDuration: duration,
            currentStreakStartDate: streakStartMoment,
            hadRelapseToday: hadRelapseToday,
            isFirstDayOfStreak: currentStreakDays == 0
        )
    }

    /// Generuje informacje o wszystkich dniach w danym miesiącu kalendarzowym.
    public func monthDays(
        for monthDate: Date,
        journeyStartDate: Date,
        relapseDates: [Date],
        checkInDates: [Date],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [CalendarDayInfo] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: monthDate),
              let dayRange = calendar.range(of: .day, in: .month, for: monthDate) else {
            return []
        }

        let effectiveStart = min(journeyStartDate, now)
        let startDay = calendar.startOfDay(for: effectiveStart)
        let today = calendar.startOfDay(for: now)

        var relapseCountsByDay: [Date: Int] = [:]
        for date in relapseDates {
            let day = calendar.startOfDay(for: date)
            relapseCountsByDay[day, default: 0] += 1
        }

        let checkInDays = Set(checkInDates.map { calendar.startOfDay(for: $0) })

        var result: [CalendarDayInfo] = []
        result.reserveCapacity(dayRange.count)

        for offset in 0..<dayRange.count {
            guard let date = calendar.date(byAdding: .day, value: offset, to: monthInterval.start) else {
                continue
            }
            let day = calendar.startOfDay(for: date)
            let dayNumber = calendar.component(.day, from: day)
            let relapses = relapseCountsByDay[day, default: 0]
            let hasCheckIn = checkInDays.contains(day)

            let status: CalendarDayStatus
            if day > today {
                status = .future
            } else if day < startDay {
                status = relapses > 0 ? .relapse : .beforeJourney
            } else if relapses > 0 {
                status = .relapse
            } else if day == today {
                status = .inProgressToday
            } else {
                status = .clean
            }

            result.append(
                CalendarDayInfo(
                    date: day,
                    dayNumber: dayNumber,
                    status: status,
                    relapseCount: relapses,
                    hasCheckIn: hasCheckIn
                )
            )
        }

        return result
    }

    /// Zwraca wspierający, pozbawiony wstydu komunikat dopasowany do sytuacji użytkownika.
    public func supportiveMessage(for summary: StreakSummary) -> String {
        if summary.hadRelapseToday {
            return "Każde potknięcie daje informację o tym, co zadziałało jako wyzwalacz. Twoja dotychczasowa droga (\(summary.totalCleanDays) czystych dni) nigdzie nie znika."
        }
        switch summary.currentStreakDays {
        case 0:
            return "Dziś budujesz pierwszy dzień na nowo. Skup się tylko na najbliższych godzinach i zadbaj o podstawy: sen, ruch, spokój."
        case 1...2:
            return "Pierwsze dni wymagają najwięcej uwagi. Masz już za sobą ważny krok — utrzymuj prostą rutynę."
        case 3...6:
            return "Nabierasz rytmu. Jeśli pojawia się napięcie, pamiętaj, że fala głodu opada w ciągu kilkunastu minut."
        case 7...13:
            return "Pełny tydzień lub więcej za Tobą. Obserwuj, które nawyki najbardziej Ci służą i wspierają spokój."
        case 14...29:
            return "Dwa tygodnie konsekwencji. Twój mózg stopniowo uczy się nowych sposobów regulowania emocji."
        default:
            return "Stabilna konsekwencja (\(summary.currentStreakDays) dni w serii). Dbaj dalej o higienę dnia, sen i czujność wobec zmęczenia."
        }
    }

    /// Formatuje czas bieżącej serii w czytelny sposób po polsku (np. "4 godz. 18 min").
    public func formattedDuration(_ interval: TimeInterval) -> String {
        let totalMinutes = max(0, Int(interval / 60))
        let days = totalMinutes / (24 * 60)
        let hours = (totalMinutes % (24 * 60)) / 60
        let minutes = totalMinutes % 60

        if days > 0 {
            return "\(days) d \(hours) godz. \(minutes) min"
        } else if hours > 0 {
            return "\(hours) godz. \(minutes) min"
        } else {
            return "\(minutes) min"
        }
    }
}
