import SwiftUI
import UIKit
import UnboundCore

/// Shared primary CTA button style.
struct UnboundPrimaryButtonStyle: ButtonStyle {
    var tint: Color = UnboundTheme.Colors.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(UnboundTheme.Typography.subheadline.weight(.semibold))
            .foregroundStyle(UnboundTheme.Colors.onAccent)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .padding(.vertical, UnboundTheme.Spacing.md)
            .padding(.horizontal, UnboundTheme.Spacing.lg)
            .background(
                RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous)
                    .fill(tint.opacity(configuration.isPressed ? 0.82 : 1.0))
            )
    }
}

/// Shared secondary button style for non-primary actions.
struct UnboundSecondaryButtonStyle: ButtonStyle {
    var foreground: Color = UnboundTheme.Colors.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(UnboundTheme.Typography.subheadline.weight(.medium))
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .padding(.vertical, UnboundTheme.Spacing.md)
            .padding(.horizontal, UnboundTheme.Spacing.lg)
            .background(
                RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous)
                    .fill(UnboundTheme.Colors.elevatedSurface.opacity(configuration.isPressed ? 0.7 : 1.0))
            )
    }
}

/// Shared list row label without decorative icon badges.
struct UnboundRowLabel: View {
    let title: String
    var subtitle: String? = nil
    let systemImage: String
    var iconTint: Color = UnboundTheme.Colors.accent

    var body: some View {
        HStack(spacing: UnboundTheme.Spacing.md) {
            Image(systemName: systemImage)
                .font(.body)
                .foregroundStyle(iconTint)
                .frame(width: 24, alignment: .center)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(UnboundTheme.Typography.rowTitle)
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(UnboundTheme.Typography.caption)
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

/// Shared compact metric display.
struct UnboundMetricCell: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
            Text(title)
                .font(UnboundTheme.Typography.caption)
                .foregroundStyle(UnboundTheme.Colors.textSecondary)
            Text(value)
                .font(UnboundTheme.Typography.metricValue)
                .monospacedDigit()
                .foregroundStyle(UnboundTheme.Colors.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Shared multiline text editor styled with design tokens.
struct UnboundTextEditor: View {
    @Binding var text: String
    var placeholder: String = ""
    var minHeight: CGFloat = 96

    var body: some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty && !placeholder.isEmpty {
                Text(placeholder)
                    .font(UnboundTheme.Typography.body)
                    .foregroundStyle(UnboundTheme.Colors.textTertiary)
                    .padding(.horizontal, UnboundTheme.Spacing.md)
                    .padding(.vertical, UnboundTheme.Spacing.md)
                    .allowsHitTesting(false)
            }
            TextEditor(text: $text)
                .font(UnboundTheme.Typography.body)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, UnboundTheme.Spacing.sm)
                .padding(.vertical, UnboundTheme.Spacing.xs)
                .frame(minHeight: minHeight)
        }
        .background(
            RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous)
                .fill(UnboundTheme.Colors.elevatedSurface)
        )
    }
}

/// Shared selectable tag chip.
struct TagChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(UnboundTheme.Typography.subheadline.weight(isSelected ? .semibold : .regular))
                .padding(.horizontal, UnboundTheme.Spacing.md)
                .padding(.vertical, UnboundTheme.Spacing.sm)
                .foregroundStyle(isSelected ? UnboundTheme.Colors.onAccent : UnboundTheme.Colors.textPrimary)
                .background(
                    RoundedRectangle(cornerRadius: UnboundTheme.Radius.small, style: .continuous)
                        .fill(isSelected ? UnboundTheme.Colors.accent : UnboundTheme.Colors.elevatedSurface)
                )
                .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = UnboundTheme.Spacing.sm

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth, currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }

        return CGSize(width: proposal.width ?? currentX, height: currentY + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var lineHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if currentX + size.width > bounds.maxX, currentX > bounds.minX {
                currentX = bounds.minX
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            view.place(at: CGPoint(x: currentX, y: currentY), proposal: ProposedViewSize(size))
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}

/// Shared timeline row for a timestamped `DayEntry`.
struct DayEntryRowView: View {
    let entry: DayEntry

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pl_PL")
        f.calendar = .autoupdatingCurrent
        f.timeZone = .autoupdatingCurrent
        f.timeStyle = .short
        return f
    }()

    private var intensityColor: Color {
        switch entry.intensity {
        case 7...10: return UnboundTheme.Colors.destructive
        case 4...6: return UnboundTheme.Colors.warning
        default: return UnboundTheme.Colors.textSecondary
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: UnboundTheme.Spacing.sm) {
                Text(Self.timeFormatter.string(from: entry.timestamp))
                    .font(UnboundTheme.Typography.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)

                Text(CravingIntensityScale.label(for: entry.intensity))
                    .font(UnboundTheme.Typography.subheadline)
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)

                Spacer()

                Text("\(entry.intensity)/10")
                    .font(UnboundTheme.Typography.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(intensityColor)
            }

            if !entry.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(entry.note)
                    .font(UnboundTheme.Typography.subheadline)
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            }

            if let metadataLine {
                Text(metadataLine)
                    .font(UnboundTheme.Typography.caption)
                    .foregroundStyle(UnboundTheme.Colors.textTertiary)
            }
        }
        .padding(.vertical, 2)
    }

    private var metadataLine: String? {
        var parts: [String] = []
        if let mood = entry.mood {
            parts.append("Nastrój \(mood)/5")
        }
        if let sleepHours = entry.sleepHours {
            parts.append(String(format: "Sen %.1f h", sleepHours))
        }
        if !entry.triggers.isEmpty {
            parts.append(entry.triggers.joined(separator: ", "))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

/// Shared daily summary strip aggregating multiple entries on a single day.
struct UnboundDailySummaryStrip: View {
    let entries: [DayEntry]

    private var averageIntensity: Double {
        guard !entries.isEmpty else { return 0 }
        let total = entries.reduce(0) { $0 + $1.intensity }
        return Double(total) / Double(entries.count)
    }

    private var peakIntensity: Int {
        entries.map(\.intensity).max() ?? 0
    }

    var body: some View {
        HStack(spacing: UnboundTheme.Spacing.lg) {
            UnboundMetricCell(title: "Wpisy", value: "\(entries.count)")
            UnboundMetricCell(title: "Średnia", value: String(format: "%.1f/10", averageIntensity))
            UnboundMetricCell(title: "Szczyt", value: "\(peakIntensity)/10")
        }
        .padding(.vertical, UnboundTheme.Spacing.xs)
    }
}

struct UnboundCompactCard: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: UnboundTheme.Spacing.sm) {
                Image(systemName: systemImage)
                    .font(.body.weight(.medium))
                    .accessibilityHidden(true)
                Text(title)
                    .font(UnboundTheme.Typography.subheadline.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "arrow.right")
                    .font(.caption.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(UnboundTheme.Colors.textPrimary)
            .padding(.horizontal, UnboundTheme.Spacing.md)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous)
                    .fill(UnboundTheme.Colors.surface)
            )
            .contentShape(RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
    }
}

struct QuickIntensityEntryButton: View {
    let action: (Int) -> Void

    @State private var intensity = 0
    @State private var isTracking = false

    var body: some View {
        Button {
            action(intensity)
            intensity = 0
        } label: {
            HStack(spacing: UnboundTheme.Spacing.md) {
                Image(systemName: "hand.draw")
                    .font(.body.weight(.medium))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
                    Text("Szybki wpis")
                        .font(UnboundTheme.Typography.subheadline.weight(.medium))
                    Text(isTracking ? "Nasilenie \(intensity)/10" : "Przytrzymaj i przeciągnij w górę")
                        .font(UnboundTheme.Typography.caption)
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                }
                Spacer()
                Text("\(intensity)")
                    .font(UnboundTheme.Typography.metricValue)
                    .monospacedDigit()
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)
                    .opacity(isTracking ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(UnboundTheme.Colors.textPrimary)
            .padding(.horizontal, UnboundTheme.Spacing.lg)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(UnboundTheme.Colors.surface, in: RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    isTracking = true
                    let nextIntensity = min(max(Int((-value.translation.height / 24).rounded()), 0), 10)
                    guard nextIntensity != intensity else { return }
                    intensity = nextIntensity
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: CGFloat(nextIntensity) / 10)
                }
                .onEnded { _ in
                    isTracking = false
                }
        )
        .accessibilityLabel("Szybki wpis")
        .accessibilityValue("Nasilenie \(intensity) na 10")
        .accessibilityHint("Przytrzymaj i przeciągnij w górę, aby ustawić nasilenie. Stuknij, aby otworzyć formularz.")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: intensity = min(intensity + 1, 10)
            case .decrement: intensity = max(intensity - 1, 0)
            @unknown default: break
            }
        }
    }
}

struct GradientCard: View {
    let title: String
    let description: String
    let icon: String
    let from: Color
    let to: Color
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.scenePhase) private var scenePhase
    @State private var isActivated: Bool
    @State private var isVisible = false

    init(
        title: String,
        description: String,
        icon: String,
        from: Color,
        to: Color,
        initiallyActivated: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.description = description
        self.icon = icon
        self.from = from
        self.to = to
        self.action = action
        self._isActivated = State(initialValue: initiallyActivated)
    }

    private var gradient: LinearGradient {
        LinearGradient(colors: [from, to], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var body: some View {
        Button {
            guard !isActivated else { return }
            withAnimation(.spring(duration: 0.5, bounce: 0.16)) {
                isActivated = true
            }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(500))
                action()
                isActivated = false
            }
        } label: {
            ZStack {
                TiltedPanel(angle: isActivated ? 0 : 15)
                    .fill(gradient)
                    .blur(radius: 18)
                    .opacity(0.48)
                    .scaleEffect(isActivated ? 1.04 : 0.96)

                TiltedPanel(angle: isActivated ? 0 : 15)
                    .fill(gradient)

                cardContent
                    .background {
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(reduceTransparency ? UnboundTheme.Colors.surface.opacity(0.96) : .clear)
                            .background {
                                if !reduceTransparency {
                                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                                        .fill(.ultraThinMaterial)
                                }
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 28, style: .continuous)
                                    .strokeBorder(UnboundTheme.Colors.background.opacity(0.28), lineWidth: 1)
                            }
                    }

                if isActivated && !reduceMotion && scenePhase == .active && isVisible {
                    floatingSquares
                        .phaseAnimator([false, true]) { content, phase in
                            content
                                .offset(y: phase ? -9 : 8)
                                .rotationEffect(.degrees(phase ? 8 : -8))
                        } animation: { _ in
                            .easeInOut(duration: 1.2)
                        }
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, UnboundTheme.Spacing.xs)
            .padding(.vertical, UnboundTheme.Spacing.md)
            .scaleEffect(isActivated ? 1.015 : 1)
            .offset(y: isActivated ? -4 : 0)
            .contentShape(Rectangle())
            .animation(reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.16), value: isActivated)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title). \(description)")
        .accessibilityHint("Otwiera \(title.lowercased())")
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
    }

    private var cardContent: some View {
        HStack(alignment: .center, spacing: UnboundTheme.Spacing.lg) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(UnboundTheme.Colors.background)
                .frame(width: 48, height: 48)
                .background(UnboundTheme.Colors.background.opacity(0.14), in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
                Text(title)
                    .font(.system(.title3, design: .serif).weight(.semibold))
                    .foregroundStyle(UnboundTheme.Colors.background)
                    .fixedSize(horizontal: false, vertical: true)
                Text(description)
                    .font(UnboundTheme.Typography.subheadline)
                    .foregroundStyle(UnboundTheme.Colors.background.opacity(0.94))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "arrow.up.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(UnboundTheme.Colors.background.opacity(0.9))
                .accessibilityHidden(true)
        }
        .padding(.horizontal, UnboundTheme.Spacing.lg)
        .padding(.vertical, UnboundTheme.Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var floatingSquares: some View {
        GeometryReader { proxy in
            ZStack {
                glassSquare(size: 26)
                    .position(x: proxy.size.width * 0.78, y: 8)
                glassSquare(size: 18)
                    .position(x: proxy.size.width * 0.9, y: proxy.size.height - 4)
            }
        }
    }

    private func glassSquare(size: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(.white.opacity(0.12))
            .background {
                if reduceTransparency {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(UnboundTheme.Colors.elevatedSurface)
                } else {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(.ultraThinMaterial)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(UnboundTheme.Colors.background.opacity(0.5), lineWidth: 1)
            }
            .frame(width: size, height: size)
    }
}

private struct TiltedPanel: Shape {
    var angle: CGFloat

    var animatableData: CGFloat {
        get { angle }
        set { angle = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let shift = min(rect.width * 0.16, abs(tan(angle * .pi / 180) * rect.height))
        let direction: CGFloat = angle < 0 ? -1 : 1
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + shift * direction, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - shift * direction, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

enum TreeRingStatus {
    case clean
    case scar
    case noData
    case today
}

struct TreeRingMark: Identifiable {
    let id: String
    let status: TreeRingStatus
    let accessibilityLabel: String
}

struct TreeRingTimeline<Center: View>: View {
    let marks: [TreeRingMark]
    let center: Center

    init(marks: [TreeRingMark], @ViewBuilder center: () -> Center) {
        self.marks = marks
        self.center = center()
    }

    var body: some View {
        Canvas { context, size in
            let centerPoint = CGPoint(x: size.width / 2, y: size.height / 2)
            let outerRadius = min(size.width, size.height) * 0.46
            let ringGap = outerRadius / CGFloat(max(marks.count, 1) + 1)

            for (index, mark) in marks.enumerated() {
                let radius = outerRadius - CGFloat(index) * ringGap
                let ringRect = CGRect(
                    x: centerPoint.x - radius,
                    y: centerPoint.y - radius,
                    width: radius * 2,
                    height: radius * 2
                )
                var ring = Path()
                ring.addEllipse(in: ringRect)
                context.stroke(ring, with: .color(color(for: mark.status)), lineWidth: 1.3)
            }

            if let scarIndex = marks.lastIndex(where: { $0.status == .scar }) {
                let angle = -CGFloat.pi / 2 + CGFloat(scarIndex) / CGFloat(max(marks.count, 1)) * 2 * .pi
                var scar = Path()
                scar.move(
                    to: CGPoint(
                        x: centerPoint.x + cos(angle) * outerRadius * 0.28,
                        y: centerPoint.y + sin(angle) * outerRadius * 0.28
                    )
                )
                scar.addLine(
                    to: CGPoint(
                        x: centerPoint.x + cos(angle) * outerRadius,
                        y: centerPoint.y + sin(angle) * outerRadius
                    )
                )
                context.stroke(scar, with: .color(UnboundTheme.Colors.urgeEnd), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }
        .accessibilityLabel(marks.map(\.accessibilityLabel).joined(separator: ", "))
        .overlay {
            center
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    private func color(for status: TreeRingStatus) -> Color {
        switch status {
        case .clean: UnboundTheme.Colors.textSecondary.opacity(0.52)
        case .scar: UnboundTheme.Colors.urgeEnd.opacity(0.84)
        case .noData: UnboundTheme.Colors.textTertiary.opacity(0.28)
        case .today: UnboundTheme.Colors.checkInStart
        }
    }

    #Preview("GradientCard — spoczynek") {
        GradientCard(
            title: "Mam głód",
            description: "Przejdź przez falę krok po kroku.",
            icon: "water.waves",
            from: UnboundTheme.Colors.urgeStart,
            to: UnboundTheme.Colors.urgeEnd,
            action: {}
        )
        .padding()
        .background(UnboundTheme.Colors.background)
    }

    #Preview("GradientCard — aktywna") {
        GradientCard(
            title: "Mam głód",
            description: "Przejdź przez falę krok po kroku.",
            icon: "water.waves",
            from: UnboundTheme.Colors.urgeStart,
            to: UnboundTheme.Colors.urgeEnd,
            initiallyActivated: true,
            action: {}
        )
        .padding()
        .background(UnboundTheme.Colors.background)
    }

    #Preview("GradientCard — duży tekst") {
        GradientCard(
            title: "Mam głód",
            description: "Przejdź przez falę krok po kroku.",
            icon: "water.waves",
            from: UnboundTheme.Colors.urgeStart,
            to: UnboundTheme.Colors.urgeEnd,
            action: {}
        )
        .padding()
        .background(UnboundTheme.Colors.background)
        .dynamicTypeSize(.accessibility3)
    }
}
