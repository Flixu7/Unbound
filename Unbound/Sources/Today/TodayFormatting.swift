import Foundation
import UnboundCore

enum TodayFormatting {
    static func time(_ date: Date, calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }

    static func day(_ date: Date, calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate("d MMM")
        return formatter.string(from: date)
    }

    static func streakLine(_ days: Int) -> String {
        let noun = days == 1 ? "dzień" : "dni"
        return "\(days) \(noun)"
    }

    static func markLabel(_ mark: TodayDayMark, calendar: Calendar = .current) -> String {
        "\(day(mark.date, calendar: calendar)) \(statusWord(mark.status))"
    }

    static func statusWord(_ status: TodayDayStatus) -> String {
        switch status {
        case .clean: return "czysty"
        case .relapse: return "potknięcie"
        case .noData: return "brak danych"
        case .today: return "dziś"
        }
    }
}
