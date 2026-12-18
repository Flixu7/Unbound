import SwiftData
import SwiftUI
import UnboundCore

struct CalendarHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [RecoveryProfile]
    @Query(sort: \RelapseEntry.timestamp, order: .reverse) private var relapses: [RelapseEntry]
    @Query(sort: \DayEntry.timestamp, order: .reverse) private var dayEntries: [DayEntry]

    @State private var displayedMonth: Date = Date()
    @State private var selectedDay: Date? = Calendar.current.startOfDay(for: Date())
    @State private var entryToEdit: DayEntry?
    @State private var addEntryContext: AddEntryContext?

    private struct AddEntryContext: Identifiable {
        let id = UUID()
        let initialDate: Date
    }

    private let streakCalculator = StreakCalculator()
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private let weekdayHeaders = ["Pn", "Wt", "Śr", "Cz", "Pt", "So", "Nd"]

    private var polishCalendar: Calendar {
        var cal = Calendar.current
        cal.firstWeekday = 2
        cal.locale = Locale(identifier: "pl_PL")
        return cal
    }

    private var monthDays: [CalendarDayInfo] {
        streakCalculator.monthDays(
            for: displayedMonth,
            journeyStartDate: profiles.first?.journeyStartDate ?? Date(),
            relapseDates: relapses.map(\.timestamp),
            checkInDates: dayEntries.map(\.timestamp),
            now: Date(),
            calendar: polishCalendar
        )
    }

    private var leadingEmptySlots: Int {
        guard let firstDate = monthDays.first?.date else { return 0 }
        let weekday = polishCalendar.component(.weekday, from: firstDate)
        return (weekday + 5) % 7
    }

    var body: some View {
        NavigationStack {
            List {
                calendarSection

                if let selectedDay {
                    dayDetailSection(for: selectedDay)
                }

                historyListSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Kalendarz")
            .sheet(item: $entryToEdit) { entry in
                DayEntrySheetView(existingEntry: entry)
            }
            .sheet(item: $addEntryContext) { ctx in
                DayEntrySheetView(initialDate: ctx.initialDate)
            }
        }
    }

    private var calendarSection: some View {
        Section {
            VStack(spacing: UnboundTheme.Spacing.md) {
                HStack {
                    Button {
                        shiftMonth(by: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)

                    Spacer()
                    Text(monthTitle(displayedMonth))
                        .font(UnboundTheme.Typography.sectionTitle)
                    Spacer()

                    Button {
                        shiftMonth(by: 1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                }

                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(weekdayHeaders, id: \.self) { header in
                        Text(header)
                            .font(UnboundTheme.Typography.caption)
                            .foregroundStyle(UnboundTheme.Colors.textSecondary)
                            .frame(maxWidth: .infinity)
                    }

                    ForEach(0..<leadingEmptySlots, id: \.self) { _ in
                        Color.clear.frame(height: 44)
                    }

                    ForEach(monthDays) { day in
                        dayCell(day)
                    }
                }

                HStack(spacing: UnboundTheme.Spacing.lg) {
                    legendItem(status: .clean, label: "Czysty dzień")
                    legendItem(status: .inProgressToday, label: "Dziś")
                    legendItem(status: .relapse, label: "Blizna")
                    Spacer()
                }
            }
            .padding(.vertical, UnboundTheme.Spacing.xs)
        }
    }

    private func dayCell(_ day: CalendarDayInfo) -> some View {
        let isSelected = selectedDay.map { polishCalendar.isDate($0, inSameDayAs: day.date) } ?? false

        return Button {
            selectedDay = day.date
        } label: {
            VStack(spacing: 2) {
                ZStack {
                    Circle()
                        .fill(day.status == .inProgressToday ? UnboundTheme.Colors.checkInStart.opacity(0.18) : .clear)
                    Circle()
                        .strokeBorder(dayColor(for: day.status), lineWidth: day.status == .beforeJourney || day.status == .future ? 1 : 2)

                    if day.status == .relapse {
                        ScarSlash()
                            .stroke(UnboundTheme.Colors.urgeEnd.opacity(0.72), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    }

                    Text("\(day.dayNumber)")
                        .font(UnboundTheme.Typography.subheadline.weight(isSelected || day.status == .inProgressToday ? .semibold : .regular))
                        .monospacedDigit()
                        .foregroundStyle(textColor(for: day.status))

                    if day.hasCheckIn {
                        Circle()
                            .fill(UnboundTheme.Colors.textPrimary)
                            .frame(width: 4, height: 4)
                            .offset(x: 13, y: -13)
                            .accessibilityHidden(true)
                    }
                }
                .frame(width: 36, height: 36)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .overlay(Circle().strokeBorder(isSelected ? UnboundTheme.Colors.textPrimary : .clear, lineWidth: 1.5).frame(width: 42, height: 42))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(day.dayNumber), \(dayStatusLabel(day.status))\(day.hasCheckIn ? ", ma wpis" : "")")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func legendItem(status: CalendarDayStatus, label: String) -> some View {
        HStack(spacing: UnboundTheme.Spacing.xs) {
            ZStack {
                Circle()
                    .strokeBorder(dayColor(for: status), lineWidth: 2)
                    .frame(width: 12, height: 12)
                if status == .relapse {
                    ScarSlash()
                        .stroke(UnboundTheme.Colors.urgeEnd, style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                        .frame(width: 12, height: 12)
                }
            }
            Text(label)
                .font(UnboundTheme.Typography.caption)
                .foregroundStyle(UnboundTheme.Colors.textSecondary)
        }
    }

    private enum DayTimelineItem: Identifiable {
        case entry(DayEntry)
        case relapse(RelapseEntry)

        var id: UUID {
            switch self {
            case .entry(let e): return e.id
            case .relapse(let r): return r.id
            }
        }

        var timestamp: Date {
            switch self {
            case .entry(let e): return e.timestamp
            case .relapse(let r): return r.timestamp
            }
        }
    }

    @ViewBuilder
    private func dayDetailSection(for day: Date) -> some View {
        let entriesForDay = dayEntries.filter { polishCalendar.isDate($0.timestamp, inSameDayAs: day) }
        let relapsesForDay = relapses.filter { polishCalendar.isDate($0.timestamp, inSameDayAs: day) }
        let timeline = (entriesForDay.map(DayTimelineItem.entry) + relapsesForDay.map(DayTimelineItem.relapse))
            .sorted { $0.timestamp < $1.timestamp }
        let isTodayOrPast = polishCalendar.startOfDay(for: day) <= polishCalendar.startOfDay(for: Date())

        Section(dayFormatter.string(from: day).capitalized) {
            if !entriesForDay.isEmpty {
                UnboundDailySummaryStrip(entries: entriesForDay)
            }

            if timeline.isEmpty {
                Text("Brak wpisów.")
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            } else {
                ForEach(timeline) { item in
                    switch item {
                    case .entry(let entry):
                        Button {
                            entryToEdit = entry
                        } label: {
                            DayEntryRowView(entry: entry)
                        }
                        .buttonStyle(.plain)
                        .swipeActions {
                            Button(role: .destructive) {
                                modelContext.delete(entry)
                                try? modelContext.save()
                                AppBootstrapService.shared.syncSharedContainers(in: modelContext)
                            } label: {
                                Label("Usuń", systemImage: UnboundTheme.Icons.delete)
                            }
                        }
                    case .relapse(let relapse):
                        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
                            HStack {
                                Text(timeFormatter.string(from: relapse.timestamp))
                                    .font(UnboundTheme.Typography.subheadline.weight(.semibold))
                                    .monospacedDigit()
                                Spacer()
                                Text("Potknięcie")
                                    .font(UnboundTheme.Typography.caption.weight(.medium))
                                    .foregroundStyle(UnboundTheme.Colors.warning)
                            }
                            if !relapse.triggers.isEmpty {
                                Text(relapse.triggers.joined(separator: ", "))
                                    .font(UnboundTheme.Typography.caption)
                                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
                            }
                            if !relapse.note.isEmpty {
                                Text(relapse.note)
                                    .font(UnboundTheme.Typography.subheadline)
                                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                modelContext.delete(relapse)
                                try? modelContext.save()
                                AppBootstrapService.shared.syncSharedContainers(in: modelContext)
                            } label: {
                                Label("Usuń", systemImage: UnboundTheme.Icons.delete)
                            }
                        }
                    }
                }
            }

            if isTodayOrPast {
                Button {
                    addEntryContext = AddEntryContext(initialDate: defaultTimestamp(for: day))
                } label: {
                    Label("Dodaj wpis", systemImage: UnboundTheme.Icons.entry)
                        .foregroundStyle(UnboundTheme.Colors.accent)
                }
            }
        }
    }

    private func defaultTimestamp(for day: Date) -> Date {
        let now = Date()
        if polishCalendar.isDate(day, inSameDayAs: now) {
            return now
        }
        let timeComps = polishCalendar.dateComponents([.hour, .minute], from: now)
        var dayComps = polishCalendar.dateComponents([.year, .month, .day], from: day)
        dayComps.hour = timeComps.hour
        dayComps.minute = timeComps.minute
        let combined = polishCalendar.date(from: dayComps) ?? day
        return min(combined, now)
    }

    private var historyListSection: some View {
        Section("Ostatnie wpisy") {
            if relapses.isEmpty && dayEntries.isEmpty {
                Text("Brak zapisanej historii.")
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            }

            ForEach(relapses.prefix(10)) { relapse in
                VStack(alignment: .leading, spacing: 2) {
                    Text("Potknięcie · \(shortDateFormatter.string(from: relapse.timestamp))")
                        .font(UnboundTheme.Typography.subheadline.weight(.medium))
                        .foregroundStyle(UnboundTheme.Colors.warning)
                    if !relapse.triggers.isEmpty {
                        Text(relapse.triggers.joined(separator: ", "))
                            .font(UnboundTheme.Typography.caption)
                            .foregroundStyle(UnboundTheme.Colors.textSecondary)
                    }
                }
                .swipeActions {
                    Button(role: .destructive) {
                        modelContext.delete(relapse)
                        try? modelContext.save()
                        AppBootstrapService.shared.syncSharedContainers(in: modelContext)
                    } label: {
                        Label("Usuń", systemImage: UnboundTheme.Icons.delete)
                    }
                }
            }

            ForEach(dayEntries.prefix(10)) { entry in
                Button {
                    entryToEdit = entry
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(shortDateFormatter.string(from: entry.timestamp))
                            .font(UnboundTheme.Typography.subheadline.weight(.medium))
                            .foregroundStyle(UnboundTheme.Colors.textPrimary)
                        Text("\(entry.intensity)/10 · \(CravingIntensityScale.label(for: entry.intensity))")
                            .font(UnboundTheme.Typography.caption)
                            .foregroundStyle(UnboundTheme.Colors.textSecondary)
                        if !entry.note.isEmpty {
                            Text(entry.note)
                                .font(UnboundTheme.Typography.caption)
                                .foregroundStyle(UnboundTheme.Colors.textTertiary)
                                .lineLimit(1)
                        }
                    }
                }
                .buttonStyle(.plain)
                .swipeActions {
                    Button(role: .destructive) {
                        modelContext.delete(entry)
                        try? modelContext.save()
                        AppBootstrapService.shared.syncSharedContainers(in: modelContext)
                    } label: {
                        Label("Usuń", systemImage: UnboundTheme.Icons.delete)
                    }
                }
            }
        }
    }

    private func shiftMonth(by value: Int) {
        if let updated = polishCalendar.date(byAdding: .month, value: value, to: displayedMonth) {
            displayedMonth = updated
        }
    }

    private func monthTitle(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: date).capitalized
    }

    private var dayFormatter: DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pl_PL")
        f.dateStyle = .full
        return f
    }

    private var shortDateFormatter: DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pl_PL")
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }

    private var timeFormatter: DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pl_PL")
        f.timeStyle = .short
        return f
    }

    private func dayColor(for status: CalendarDayStatus) -> Color {
        switch status {
        case .beforeJourney, .future:
            return UnboundTheme.Colors.textTertiary.opacity(0.5)
        case .clean:
            return UnboundTheme.Colors.textSecondary
        case .inProgressToday:
            return UnboundTheme.Colors.checkInStart
        case .relapse:
            return UnboundTheme.Colors.urgeEnd
        }
    }

    private func textColor(for status: CalendarDayStatus) -> Color {
        switch status {
        case .beforeJourney, .future:
            return UnboundTheme.Colors.textTertiary
        case .inProgressToday:
            return UnboundTheme.Colors.textPrimary
        case .clean, .relapse:
            return UnboundTheme.Colors.textPrimary
        }
    }

    private func dayStatusLabel(_ status: CalendarDayStatus) -> String {
        switch status {
        case .beforeJourney: "przed rozpoczęciem"
        case .clean: "czysty dzień"
        case .inProgressToday: "dziś"
        case .relapse: "potknięcie, blizna"
        case .future: "przyszły dzień"
        }
    }
}

private struct ScarSlash: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.width * 0.25, y: rect.height * 0.78))
        path.addLine(to: CGPoint(x: rect.width * 0.75, y: rect.height * 0.22))
        return path
    }
}

#Preview("Kalendarz — puste dane") {
    NavigationStack {
        CalendarHistoryView()
    }
    .modelContainer(
        for: [RecoveryProfile.self, RelapseEntry.self, DayEntry.self],
        inMemory: true
    )
}
