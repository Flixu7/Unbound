import SwiftUI
import UnboundCore
import WidgetKit

struct CounterWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: SharedWidgetSnapshot
}

struct CounterTimelineProvider: TimelineProvider {
    private let bridge = SharedDataBridge()

    func placeholder(in context: Context) -> CounterWidgetEntry {
        CounterWidgetEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (CounterWidgetEntry) -> Void) {
        let snap = context.isPreview ? SharedWidgetSnapshot(currentStreakDays: 14, longestStreakDays: 21, totalCleanDays: 38, widgetLabel: "Postęp") : bridge.loadWidgetSnapshot()
        completion(CounterWidgetEntry(date: Date(), snapshot: snap))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CounterWidgetEntry>) -> Void) {
        let now = Date()
        let snap = bridge.loadWidgetSnapshot()
        let entry = CounterWidgetEntry(date: now, snapshot: snap)

        // Odświeżenie o najbliższej północy lub za 2 godziny
        let calendar = Calendar.current
        let nextMidnight = calendar.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 1),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(3600 * 2)
        let refreshDate = min(nextMidnight, now.addingTimeInterval(3600 * 2))

        completion(Timeline(entries: [entry], policy: .after(refreshDate)))
    }
}

struct NeutralCounterWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CounterWidgetEntry

    private let bg = Color(red: 0.043, green: 0.059, blue: 0.078)
    private let card = Color(red: 0.106, green: 0.141, blue: 0.188)
    private let accent = Color(red: 0.204, green: 0.827, blue: 0.600)
    private let textPrimary = Color(red: 0.945, green: 0.961, blue: 0.976)
    private let textSecondary = Color(red: 0.580, green: 0.639, blue: 0.722)

    var body: some View {
        Group {
            if family == .systemMedium {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.snapshot.widgetLabel)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(textSecondary)
                        Text("\(entry.snapshot.currentStreakDays)")
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(accent)
                        Text(entry.snapshot.currentStreakDays == 1 ? "dzień" : "dni")
                            .font(.caption)
                            .foregroundStyle(textSecondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 8) {
                        metricChip(title: "Rekord", value: "\(entry.snapshot.longestStreakDays) d")
                        metricChip(title: "Łącznie", value: "\(entry.snapshot.totalCleanDays) d")
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(entry.snapshot.widgetLabel)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(textSecondary)
                        Spacer()
                        Circle()
                            .fill(accent)
                            .frame(width: 7, height: 7)
                    }
                    Spacer()
                    Text("\(entry.snapshot.currentStreakDays)")
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(accent)
                    Text(entry.snapshot.currentStreakDays == 1 ? "dzień" : "dni")
                        .font(.caption)
                        .foregroundStyle(textPrimary.opacity(0.8))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
        }
        .containerBackground(bg, for: .widget)
    }

    private func metricChip(title: String, value: String) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(textSecondary)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(textPrimary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(card))
    }
}

struct NeutralCounterWidget: Widget {
    let kind: String = "UnboundNeutralCounterWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CounterTimelineProvider()) { entry in
            NeutralCounterWidgetView(entry: entry)
        }
        .configurationDisplayName("Licznik")
        .description("Minimalistyczny, neutralny licznik dni.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct UnboundWidgetBundle: WidgetBundle {
    var body: some Widget {
        NeutralCounterWidget()
    }
}
