import SwiftData
import SwiftUI
import UnboundCore

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [RecoveryProfile]
    @Query(sort: \RelapseEntry.timestamp, order: .forward) private var relapses: [RelapseEntry]
    @Query(sort: \DayEntry.timestamp, order: .forward) private var dayEntries: [DayEntry]
    @Query(sort: \UrgeLog.timestamp, order: .forward) private var urgeLogs: [UrgeLog]
    @Query(sort: \IfThenPlan.createdAt, order: .reverse) private var plans: [IfThenPlan]
    @Query(sort: \PersonalReason.createdAt, order: .reverse) private var reasons: [PersonalReason]

    @Binding private var selectedTab: Int
    @State private var showSOS = false
    @State private var showAddEntry = false
    @State private var quickEntryIntensity = 0
    @State private var entryToEdit: DayEntry?
    @State private var showRelapseSheet = false
    @State private var showStartDatePicker = false
    @State private var editedStartDate = Date()

    init(selectedTab: Binding<Int> = .constant(0)) {
        self._selectedTab = selectedTab
    }

    private let streakCalculator = StreakCalculator()
    private var profile: RecoveryProfile? { profiles.first }
    private var now: Date { Date() }

    private var summary: StreakSummary {
        streakCalculator.calculate(
            journeyStartDate: profile?.journeyStartDate ?? now,
            relapseDates: relapses.map(\.timestamp),
            now: now,
            calendar: .current
        )
    }

    private var todayEntries: [DayEntry] {
        dayEntries.filter {
            TodayDayFilter.isVisibleToday($0.timestamp, now: now, calendar: .current)
        }
    }

    private var todayRelapses: [RelapseEntry] {
        relapses.filter {
            TodayDayFilter.isVisibleToday($0.timestamp, now: now, calendar: .current)
        }
    }

    private var todayLogs: [TodayLogInput] {
        let entryLogs = dayEntries.map {
            TodayLogInput(
                id: $0.id,
                timestamp: $0.timestamp,
                isRelapse: false,
                intensity: $0.intensity,
                triggers: $0.triggers
            )
        }
        let relapseLogs = relapses.map {
            TodayLogInput(
                id: $0.id,
                timestamp: $0.timestamp,
                isRelapse: true,
                intensity: nil,
                triggers: $0.triggers
            )
        }
        let urgeEntryLogs = urgeLogs.map {
            TodayLogInput(
                id: $0.id,
                timestamp: $0.timestamp,
                isRelapse: false,
                intensity: $0.intensityBefore,
                triggers: $0.triggers
            )
        }
        return entryLogs + relapseLogs + urgeEntryLogs
    }

    private var selectedPlan: IfThenPlan? {
        let activePlans = plans.filter(\.isActive)
        let inputs = activePlans.map {
            TodayPlanInput(
                triggerCondition: $0.triggerCondition,
                actionPlan: $0.actionPlan,
                isActive: $0.isActive
            )
        }
        let hour = Calendar.current.component(.hour, from: now)
        guard let selected = TodayPlanSelector.select(
            plans: inputs,
            lastTriggers: TodayPlanSelector.lastTriggers(from: todayLogs, now: now),
            hour: hour
        ) else {
            return nil
        }
        return activePlans.first {
            $0.triggerCondition == selected.triggerCondition && $0.actionPlan == selected.actionPlan
        }
    }

    private enum TimelineItem: Identifiable {
        case entry(DayEntry)
        case relapse(RelapseEntry)

        var id: UUID {
            switch self {
            case .entry(let entry): entry.id
            case .relapse(let relapse): relapse.id
            }
        }

        var timestamp: Date {
            switch self {
            case .entry(let entry): entry.timestamp
            case .relapse(let relapse): relapse.timestamp
            }
        }
    }

    private var todayTimeline: [TimelineItem] {
        (todayEntries.map(TimelineItem.entry) + todayRelapses.map(TimelineItem.relapse))
            .sorted { $0.timestamp < $1.timestamp }
    }

    private var treeMarks: [TreeRingMark] {
        TodayStreakMarks.marks(
            journeyStartDate: profile?.journeyStartDate ?? now,
            relapseDates: relapses.map(\.timestamp),
            now: now,
            calendar: .current
        ).map { mark in
            let status: TreeRingStatus
            switch mark.status {
            case .clean: status = .clean
            case .relapse: status = .scar
            case .noData: status = .noData
            case .today: status = .today
            }
            return TreeRingMark(
                id: String(mark.date.timeIntervalSince1970),
                status: status,
                accessibilityLabel: TodayFormatting.markLabel(mark)
            )
        }
    }

    private var greeting: String {
        switch Calendar.current.component(.hour, from: now) {
        case 6..<12: "Dzień dobry"
        case 12..<18: "Dziś"
        case 18..<22: "Wieczór"
        default: "Noc"
        }
    }

    private var planHeading: String {
        switch Calendar.current.component(.hour, from: now) {
        case 6..<12: "Plan na rano"
        case 12..<18: "Jeden plan na teraz"
        case 18..<22: "Plan na wieczór"
        default: "Plan na noc"
        }
    }

    private var isNight: Bool {
        Calendar.current.component(.hour, from: now) >= 22
            || Calendar.current.component(.hour, from: now) < 6
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: UnboundTheme.Spacing.lg) {
                    heading
                    streakSection
                    actionSection
                    planSection
                    timelineSection
                    reasonSection
                    relapseAction
                }
                .padding(.horizontal, UnboundTheme.Spacing.lg)
                .padding(.top, UnboundTheme.Spacing.lg)
                .padding(.bottom, UnboundTheme.Spacing.xxl)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .safeAreaPadding(.bottom, UnboundTheme.Spacing.xxl * 2)
            .background(UnboundTheme.Colors.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .fullScreenCover(isPresented: $showSOS) {
                CravingSOSView()
            }
            .sheet(isPresented: $showAddEntry) {
                DayEntrySheetView(initialIntensity: quickEntryIntensity)
            }
            .sheet(item: $entryToEdit) { entry in
                DayEntrySheetView(existingEntry: entry)
            }
            .sheet(isPresented: $showRelapseSheet) {
                RelapseSheetView(totalCleanDays: summary.totalCleanDays)
            }
            .sheet(isPresented: $showStartDatePicker) {
                startDateSheet
            }
        }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
            Text(greeting)
                .font(.system(.largeTitle, design: .serif).weight(.semibold))
                .foregroundStyle(UnboundTheme.Colors.textPrimary)
            Text(TodayFormatting.day(now))
                .font(UnboundTheme.Typography.subheadline)
                .foregroundStyle(UnboundTheme.Colors.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var streakSection: some View {
        VStack(spacing: UnboundTheme.Spacing.md) {
            TreeRingTimeline(marks: treeMarks) {
                VStack(spacing: UnboundTheme.Spacing.xs) {
                    Text("\(summary.currentStreakDays)")
                        .font(UnboundTheme.Typography.heroNumber)
                        .monospacedDigit()
                        .foregroundStyle(UnboundTheme.Colors.textPrimary)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                    Text(summary.currentStreakDays == 1 ? "dzień" : "dni")
                        .font(UnboundTheme.Typography.subheadline)
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                }
                .accessibilityLabel("Seria: \(TodayFormatting.streakLine(summary.currentStreakDays))")
            }
            .frame(maxWidth: 190)

            Button {
                editedStartDate = profile?.journeyStartDate ?? now
                showStartDatePicker = true
            } label: {
                Label("Początek: \(TodayFormatting.day(profile?.journeyStartDate ?? now))", systemImage: UnboundTheme.Icons.startDate)
                    .font(UnboundTheme.Typography.caption)
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Zmień datę rozpoczęcia")
        }
        .frame(maxWidth: .infinity)
    }

    private var actionSection: some View {
        VStack(spacing: UnboundTheme.Spacing.md) {
            GradientCard(
                title: "Mam głód",
                description: "Przejdź przez falę krok po kroku.",
                icon: "water.waves",
                from: UnboundTheme.Colors.urgeStart.opacity(isNight ? 0.62 : 1),
                to: UnboundTheme.Colors.urgeEnd.opacity(isNight ? 0.62 : 1)
            ) {
                showSOS = true
            }

            HStack(spacing: UnboundTheme.Spacing.sm) {
                UnboundCompactCard(title: "Check-in", systemImage: "checkmark.circle") {
                    showAddEntry = true
                }
                UnboundCompactCard(title: "Postęp", systemImage: "chart.line.uptrend.xyaxis") {
                    selectedTab = 2
                }
            }

            QuickIntensityEntryButton { intensity in
                quickEntryIntensity = intensity
                showAddEntry = true
            }
        }
    }

    private var planSection: some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.md) {
            sectionHeading(planHeading)
            if let plan = selectedPlan {
                VStack(alignment: .leading, spacing: UnboundTheme.Spacing.md) {
                    VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
                        Text("Jeśli \(plan.triggerCondition)")
                            .font(UnboundTheme.Typography.subheadline)
                            .foregroundStyle(UnboundTheme.Colors.textSecondary)
                        Text("→ \(plan.actionPlan)")
                            .font(UnboundTheme.Typography.body)
                            .foregroundStyle(UnboundTheme.Colors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Button("Zastosowałem plan") {
                        plan.timesUsed += 1
                        try? modelContext.save()
                    }
                    .font(UnboundTheme.Typography.subheadline.weight(.medium))
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)
                    .frame(minHeight: 44, alignment: .leading)
                }
                .padding(UnboundTheme.Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous)
                        .fill(UnboundTheme.Colors.surface)
                )
            } else {
                Button {
                    selectedTab = 3
                } label: {
                    Text("Dodaj plan „Jeśli → To” w Narzędziach.")
                        .font(UnboundTheme.Typography.subheadline)
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.md) {
            sectionHeading("Dzisiejszy zapis")
            if todayEntries.isEmpty {
                Text("Wpisy pojawią się tu po pierwszym check-inie.")
                    .font(UnboundTheme.Typography.subheadline)
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, UnboundTheme.Spacing.sm)
            } else {
                UnboundDailySummaryStrip(entries: todayEntries)
                Rectangle()
                    .fill(UnboundTheme.Colors.separator)
                    .frame(height: 1)

                ForEach(todayTimeline) { item in
                    switch item {
                    case .entry(let entry):
                        Button {
                            entryToEdit = entry
                        } label: {
                            DayEntryRowView(entry: entry)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Usuń wpis", systemImage: UnboundTheme.Icons.delete, role: .destructive) {
                                delete(entry)
                            }
                        }
                    case .relapse(let relapse):
                        relapseRow(relapse)
                            .contextMenu {
                                Button("Usuń wpis", systemImage: UnboundTheme.Icons.delete, role: .destructive) {
                                    modelContext.delete(relapse)
                                    try? modelContext.save()
                                    AppBootstrapService.shared.syncSharedContainers(in: modelContext)
                                }
                            }
                    }
                    Rectangle()
                        .fill(UnboundTheme.Colors.separator.opacity(0.7))
                        .frame(height: 1)
                }
            }
            Button {
                showAddEntry = true
            } label: {
                Label("Dodaj wpis", systemImage: UnboundTheme.Icons.entry)
                    .font(UnboundTheme.Typography.subheadline.weight(.medium))
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
        }
    }

    private var reasonSection: some View {
        Group {
            if let reason = reasons.first(where: \.isPinned) ?? reasons.first {
                VStack(alignment: .leading, spacing: UnboundTheme.Spacing.sm) {
                    sectionHeading("Po co")
                    Text(reason.text)
                        .font(UnboundTheme.Typography.body)
                        .foregroundStyle(UnboundTheme.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var relapseAction: some View {
        Button {
            showRelapseSheet = true
        } label: {
            Text("Odnotuj potknięcie")
                .font(UnboundTheme.Typography.subheadline)
                .foregroundStyle(UnboundTheme.Colors.textSecondary)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.plain)
    }

    private var startDateSheet: some View {
        NavigationStack {
            Form {
                Section("Początek") {
                    DatePicker(
                        "Data startu",
                        selection: $editedStartDate,
                        in: ...now,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.graphical)
                }
            }
            .navigationTitle("Data startu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj") { showStartDatePicker = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") {
                        if let profile {
                            profile.journeyStartDate = TodayDayFilter.clampedToNow(editedStartDate, now: now)
                            try? modelContext.save()
                            AppBootstrapService.shared.syncSharedContainers(in: modelContext)
                        }
                        showStartDatePicker = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func sectionHeading(_ title: String) -> some View {
        Text(title)
            .font(UnboundTheme.Typography.sectionTitle)
            .foregroundStyle(UnboundTheme.Colors.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func relapseRow(_ relapse: RelapseEntry) -> some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
            HStack {
                Text(TodayFormatting.time(relapse.timestamp))
                    .font(UnboundTheme.Typography.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)
                Spacer()
                Text("Potknięcie")
                    .font(UnboundTheme.Typography.caption)
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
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
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, UnboundTheme.Spacing.xs)
    }

    private func delete(_ entry: DayEntry) {
        modelContext.delete(entry)
        try? modelContext.save()
        AppBootstrapService.shared.syncSharedContainers(in: modelContext)
    }
}
