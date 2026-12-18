import SwiftUI
import UIKit

struct TodayCravingButton: View {
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            Text("Mam głód")
                .font(UnboundTheme.Typography.body.weight(.semibold))
                .foregroundStyle(UnboundTheme.Colors.onAccent)
                .frame(maxWidth: .infinity, minHeight: 64)
                .contentShape(Rectangle())
        }
        .buttonStyle(TodayFilledButtonStyle(reduceMotion: reduceMotion))
        .accessibilityLabel("Mam głód")
    }
}

struct TodayAddEntryButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Dodaj wpis")
                .font(UnboundTheme.Typography.body.weight(.medium))
                .foregroundStyle(UnboundTheme.Colors.accent)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Dodaj wpis")
    }
}

struct TodayRelapseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Odnotuj potknięcie")
                .font(UnboundTheme.Typography.body)
                .foregroundStyle(UnboundTheme.Colors.warning)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Odnotuj potknięcie")
    }
}

private struct TodayFilledButtonStyle: ButtonStyle {
    var reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: UnboundTheme.Radius.large, style: .continuous)
                    .fill(UnboundTheme.Colors.accent.opacity(configuration.isPressed ? 0.82 : 1))
            )
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
