import SwiftUI
import UIKit

/// Single source of truth for Unbound's Apple HIG-aligned visual design tokens.
enum UnboundTheme {
    enum Colors {
        static let background = Color(red: 23 / 255, green: 21 / 255, blue: 19 / 255)
        static let surface = Color(red: 34 / 255, green: 31 / 255, blue: 28 / 255)
        static let elevatedSurface = Color(red: 44 / 255, green: 40 / 255, blue: 36 / 255)
        static let separator = Color(red: 76 / 255, green: 70 / 255, blue: 63 / 255)

        static let textPrimary = Color(red: 237 / 255, green: 230 / 255, blue: 217 / 255)
        static let textSecondary = Color(red: 190 / 255, green: 182 / 255, blue: 169 / 255)
        static let textTertiary = Color(red: 151 / 255, green: 143 / 255, blue: 132 / 255)

        static let accent = textPrimary
        static let onAccent = background
        static let warning = Color(red: 210 / 255, green: 166 / 255, blue: 91 / 255)
        static let destructive = Color(red: 231 / 255, green: 112 / 255, blue: 112 / 255)

        static let urgeStart = Color(red: 1, green: 188 / 255, blue: 0)
        static let urgeEnd = Color(red: 1, green: 0, blue: 88 / 255)
        static let checkInStart = Color(red: 3 / 255, green: 169 / 255, blue: 244 / 255)
        static let checkInEnd = urgeEnd
        static let progressStart = Color(red: 77 / 255, green: 1, blue: 3 / 255)
        static let progressEnd = Color(red: 0, green: 208 / 255, blue: 1)
    }

    enum Typography {
        static let heroNumber = Font.system(.largeTitle, design: .serif).weight(.bold)
        static let metricValue = Font.system(.title3, design: .serif).weight(.semibold)
        static let sectionTitle = Font.system(.headline, design: .serif).weight(.semibold)
        static let rowTitle = Font.body
        static let body = Font.body
        static let subheadline = Font.subheadline
        static let caption = Font.caption
        static let footnote = Font.footnote
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    enum Radius {
        static let small: CGFloat = 8
        static let medium: CGFloat = 16
        static let large: CGFloat = 24
    }

    enum Icons {
        static let today = "calendar.day.timeline.left"
        static let calendar = "calendar"
        static let stats = "chart.bar"
        static let tools = "wrench.and.screwdriver"
        static let settings = "gearshape"
        static let craving = "waveform.path.ecg"
        static let entry = "plus.circle"
        static let relapse = "arrow.uturn.backward"
        static let streak = "checkmark.circle"
        static let reason = "bookmark"
        static let plan = "arrow.triangle.branch"
        static let cbt = "brain"
        static let activity = "figure.walk"
        static let partner = "person.2"
        static let blocker = "shield"
        static let privacy = "lock"
        static let notifications = "bell"
        static let widget = "square.grid.2x2"
        static let help = "cross.case"
        static let add = "plus"
        static let delete = "trash"
        static let time = "clock"
        static let startDate = "calendar.badge.clock"
    }
}
