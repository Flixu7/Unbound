import SwiftUI
import UnboundCore

struct TodayStreakHeader: View {
    let streakDays: Int
    let showsStreakCount: Bool
    let marks: [TodayDayMark]

    var body: some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.sm) {
            if showsStreakCount {
                Text(TodayFormatting.streakLine(streakDays))
                    .font(.largeTitle.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)
                    .accessibilityLabel("Seria \(TodayFormatting.streakLine(streakDays))")
            }

            HStack(spacing: UnboundTheme.Spacing.xs) {
                ForEach(marks) { mark in
                    TodayDayMarkGlyph(status: mark.status)
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(marks.map { TodayFormatting.markLabel($0) }.joined(separator: ", "))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct TodayDayMarkGlyph: View {
    let status: TodayDayStatus

    var body: some View {
        glyph
            .frame(maxWidth: .infinity, minHeight: UnboundTheme.Spacing.lg)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var glyph: some View {
        switch status {
        case .clean:
            Circle()
                .fill(UnboundTheme.Colors.accent)
                .frame(width: 12, height: 12)
        case .relapse:
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(UnboundTheme.Colors.warning)
                .frame(width: 12, height: 12)
        case .noData:
            Circle()
                .strokeBorder(UnboundTheme.Colors.textTertiary, lineWidth: 1.5)
                .frame(width: 12, height: 12)
        case .today:
            Capsule(style: .continuous)
                .fill(UnboundTheme.Colors.accent)
                .frame(width: 16, height: 8)
        }
    }
}
