import SwiftData
import SwiftUI
import UnboundCore

struct ToolsHubView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [RecoveryProfile]
    @Query(sort: \RelapseEntry.timestamp, order: .reverse) private var relapses: [RelapseEntry]
    @Query(sort: \IfThenPlan.createdAt, order: .reverse) private var plans: [IfThenPlan]
    @Query(sort: \PersonalReason.createdAt, order: .reverse) private var reasons: [PersonalReason]
    @Query(sort: \ReplacementActivity.timesUsed, order: .reverse) private var activities: [ReplacementActivity]
    @Query(sort: \UrgeLog.timestamp, order: .reverse) private var urgeLogs: [UrgeLog]

    @State private var activeExercise: CBTExerciseDefinition?

    private let streakCalculator = StreakCalculator()

    private var summary: StreakSummary {
        streakCalculator.calculate(
            journeyStartDate: profiles.first?.journeyStartDate ?? Date(),
            relapseDates: relapses.map(\.timestamp),
            now: Date(),
            calendar: .current
        )
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Plany i techniki") {
                    NavigationLink {
                        IfThenPlansView()
                    } label: {
                        UnboundRowLabel(
                            title: "Plany „Jeśli → To”",
                            subtitle: "Aktywne: \(plans.filter(\.isActive).count)",
                            systemImage: UnboundTheme.Icons.plan
                        )
                    }

                    NavigationLink {
                        CBTExercisesListView(activeExercise: $activeExercise)
                    } label: {
                        UnboundRowLabel(
                            title: "Ćwiczenia CBT i ACT",
                            subtitle: "\(CBTContentLibrary.exercises.count) ćwiczenia",
                            systemImage: UnboundTheme.Icons.cbt
                        )
                    }
                }

                Section("Motywacja i działanie") {
                    NavigationLink {
                        PersonalReasonsView()
                    } label: {
                        UnboundRowLabel(
                            title: "Moje powody",
                            subtitle: "Zapisane: \(reasons.count)",
                            systemImage: UnboundTheme.Icons.reason
                        )
                    }

                    NavigationLink {
                        ReplacementActivitiesView()
                    } label: {
                        UnboundRowLabel(
                            title: "Czynności zastępcze",
                            subtitle: "Opcje: \(activities.count)",
                            systemImage: UnboundTheme.Icons.activity
                        )
                    }
                }

                Section("Wsparcie") {
                    NavigationLink {
                        AccountabilityPartnerView(summary: summary)
                    } label: {
                        UnboundRowLabel(
                            title: "Partner odpowiedzialności",
                            subtitle: "Ręczne wysłanie przez Share Sheet",
                            systemImage: UnboundTheme.Icons.partner
                        )
                    }
                }

                Section("Historia") {
                    NavigationLink {
                        HelpfulHistoryView()
                    } label: {
                        UnboundRowLabel(
                            title: "Co wcześniej pomagało",
                            subtitle: "Zapisane sposoby: \(Set(urgeLogs.map(\.strategyUsed)).count)",
                            systemImage: "clock.arrow.circlepath"
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(UnboundTheme.Colors.background)
            .navigationTitle("Narzędzia")
            .sheet(item: $activeExercise) { exercise in
                CBTExerciseRunnerView(exercise: exercise)
            }
        }
    }
}

struct HelpfulHistoryView: View {
    @Query(sort: \UrgeLog.timestamp, order: .reverse) private var urgeLogs: [UrgeLog]

    private var helpfulLogs: [UrgeLog] {
        urgeLogs.filter { $0.intensityAfter < $0.intensityBefore }
    }

    var body: some View {
        List {
            Section {
                if helpfulLogs.isEmpty {
                    Text("Historia pojawi się po zapisaniu epizodu, w którym nasilenie spadło.")
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                } else {
                    ForEach(helpfulLogs) { log in
                        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
                            HStack {
                                Text(log.strategyUsed)
                                    .font(UnboundTheme.Typography.subheadline.weight(.medium))
                                    .foregroundStyle(UnboundTheme.Colors.textPrimary)
                                Spacer()
                                Text("−\(log.intensityBefore - log.intensityAfter) pkt")
                                    .font(UnboundTheme.Typography.caption.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(UnboundTheme.Colors.checkInStart)
                            }
                            Text(log.timestamp, format: .dateTime.day().month().hour().minute())
                                .font(UnboundTheme.Typography.caption)
                                .foregroundStyle(UnboundTheme.Colors.textSecondary)
                            if !log.triggers.isEmpty {
                                Text(log.triggers.joined(separator: ", "))
                                    .font(UnboundTheme.Typography.caption)
                                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
                            }
                        }
                        .padding(.vertical, UnboundTheme.Spacing.xs)
                    }
                }
            } header: {
                Text("Epizody z mniejszym nasileniem po")
            } footer: {
                Text("To zapis Twoich doświadczeń, nie ocena skuteczności metody.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(UnboundTheme.Colors.background)
        .navigationTitle("Co pomagało")
    }
}

struct IfThenPlansView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \IfThenPlan.createdAt, order: .reverse) private var plans: [IfThenPlan]

    @State private var triggerText = ""
    @State private var actionText = ""
    @State private var showAddSheet = false

    var body: some View {
        List {
            Section {
                ForEach(plans) { plan in
                    VStack(alignment: .leading, spacing: UnboundTheme.Spacing.sm) {
                        HStack {
                            Text("Jeśli \(plan.triggerCondition)")
                                .font(UnboundTheme.Typography.subheadline.weight(.semibold))
                                .foregroundStyle(UnboundTheme.Colors.textPrimary)
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { plan.isActive },
                                set: { newValue in
                                    plan.isActive = newValue
                                    try? modelContext.save()
                                }
                            ))
                            .labelsHidden()
                        }
                        Text("→ \(plan.actionPlan)")
                            .font(UnboundTheme.Typography.body)
                            .foregroundStyle(UnboundTheme.Colors.textSecondary)

                        HStack {
                            Text("Użyto \(plan.timesUsed)x")
                                .font(UnboundTheme.Typography.caption)
                                .foregroundStyle(UnboundTheme.Colors.textSecondary)
                            Spacer()
                            Button("Użyłem") {
                                plan.timesUsed += 1
                                try? modelContext.save()
                            }
                            .font(UnboundTheme.Typography.caption.weight(.medium))
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding(.vertical, UnboundTheme.Spacing.xs)
                }
                .onDelete { offsets in
                    for idx in offsets {
                        modelContext.delete(plans[idx])
                    }
                    try? modelContext.save()
                }
            }
        }
        .navigationTitle("Plany Jeśli → To")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: UnboundTheme.Icons.add)
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            NavigationStack {
                Form {
                    Section("Jeśli...") {
                        TextField("np. czuję nudę po powrocie do domu", text: $triggerText, axis: .vertical)
                    }
                    Section("to...") {
                        TextField("np. odkładam telefon i idę na spacer", text: $actionText, axis: .vertical)
                    }
                }
                .navigationTitle("Nowy plan")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Anuluj") { showAddSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Dodaj") {
                            let t = triggerText.trimmingCharacters(in: .whitespacesAndNewlines)
                            let a = actionText.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !t.isEmpty, !a.isEmpty else { return }
                            modelContext.insert(IfThenPlan(triggerCondition: t, actionPlan: a))
                            try? modelContext.save()
                            triggerText = ""
                            actionText = ""
                            showAddSheet = false
                        }
                    }
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}

struct CBTExercisesListView: View {
    @Binding var activeExercise: CBTExerciseDefinition?

    var body: some View {
        List {
            ForEach(CBTContentLibrary.exercises) { exercise in
                Button {
                    activeExercise = exercise
                } label: {
                    VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
                        HStack {
                            Text(exercise.methodTag)
                                .font(UnboundTheme.Typography.caption.weight(.medium))
                                .foregroundStyle(UnboundTheme.Colors.accent)
                            Spacer()
                            Text("\(exercise.durationMinutes) min")
                                .font(UnboundTheme.Typography.caption)
                                .foregroundStyle(UnboundTheme.Colors.textSecondary)
                        }
                        Text(exercise.title)
                            .font(UnboundTheme.Typography.sectionTitle)
                            .foregroundStyle(UnboundTheme.Colors.textPrimary)
                        Text(exercise.subtitle)
                            .font(UnboundTheme.Typography.subheadline)
                            .foregroundStyle(UnboundTheme.Colors.textSecondary)
                    }
                    .padding(.vertical, UnboundTheme.Spacing.xs)
                }
            }
        }
        .navigationTitle("Ćwiczenia CBT i ACT")
    }
}

struct CBTExerciseRunnerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let exercise: CBTExerciseDefinition
    @State private var answers: [String: String] = [:]
    @State private var savedToJournal = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(exercise.summaryExplanation)
                        .font(UnboundTheme.Typography.subheadline)
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                } header: {
                    Text(exercise.methodTag)
                }

                ForEach(exercise.steps) { step in
                    Section {
                        Text(step.prompt)
                            .font(UnboundTheme.Typography.subheadline)
                            .foregroundStyle(UnboundTheme.Colors.textSecondary)
                        TextField(
                            step.placeholder,
                            text: Binding(
                                get: { answers[step.id, default: ""] },
                                set: { answers[step.id] = $0 }
                            ),
                            axis: .vertical
                        )
                        .lineLimit(3...6)
                    } header: {
                        Text(step.title)
                    }
                }

                Section {
                    Button("Dopisz wnioski do dzisiejszego wpisu") {
                        appendSummaryToTodayEntry()
                        savedToJournal = true
                    }
                    .disabled(answers.values.allSatisfy { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
                }
            }
            .navigationTitle(exercise.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zamknij") { dismiss() }
                }
            }
            .alert("Zapisano w dzienniku", isPresented: $savedToJournal) {
                Button("OK") { dismiss() }
            } message: {
                Text("Odpowiedzi zostały dołączone do dzisiejszego wpisu.")
            }
        }
        .preferredColorScheme(.dark)
    }

    private func appendSummaryToTodayEntry() {
        let lines = exercise.steps.compactMap { step -> String? in
            let text = answers[step.id, default: ""].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return nil }
            return "• \(step.title): \(text)"
        }
        guard !lines.isEmpty else { return }

        let block = "[\(exercise.title)]\n" + lines.joined(separator: "\n")
        let cal = Calendar.current
        let descriptor = FetchDescriptor<DayEntry>(
            sortBy: [SortDescriptor(\DayEntry.timestamp, order: .reverse)]
        )
        let existing = ((try? modelContext.fetch(descriptor)) ?? [])
            .first { cal.isDateInToday($0.timestamp) }

        if let existing {
            existing.note = existing.note.isEmpty ? block : existing.note + "\n\n" + block
        } else {
            modelContext.insert(DayEntry(timestamp: Date(), intensity: 0, note: block))
        }
        try? modelContext.save()
        AppBootstrapService.shared.syncSharedContainers(in: modelContext)
    }
}

struct PersonalReasonsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PersonalReason.createdAt, order: .reverse) private var reasons: [PersonalReason]
    @State private var newReason = ""

    var body: some View {
        List {
            Section("Dodaj powód") {
                HStack {
                    TextField("Dlaczego ta zmiana jest ważna?", text: $newReason)
                    Button("Dodaj") {
                        let trimmed = newReason.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        modelContext.insert(PersonalReason(text: trimmed, isPinned: reasons.isEmpty))
                        try? modelContext.save()
                        newReason = ""
                    }
                }
            }

            Section("Twoje powody") {
                ForEach(reasons) { reason in
                    HStack {
                        Text(reason.text)
                        Spacer()
                        Button {
                            reason.isPinned.toggle()
                            try? modelContext.save()
                        } label: {
                            Image(systemName: reason.isPinned ? "pin.fill" : "pin")
                                .foregroundStyle(reason.isPinned ? UnboundTheme.Colors.accent : UnboundTheme.Colors.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .onDelete { offsets in
                    for idx in offsets {
                        modelContext.delete(reasons[idx])
                    }
                    try? modelContext.save()
                }
            }
        }
        .navigationTitle("Moje powody")
    }
}

struct ReplacementActivitiesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ReplacementActivity.timesUsed, order: .reverse) private var activities: [ReplacementActivity]

    @State private var title = ""
    @State private var category = "Ruch"
    @State private var minutes = 10

    private let categories = ["Ruch", "Ciało", "Środowisko", "Kontakt", "Uwaga", "Oddech"]

    var body: some View {
        List {
            Section("Nowa czynność") {
                TextField("Opis czynności", text: $title)
                Picker("Kategoria", selection: $category) {
                    ForEach(categories, id: \.self) { Text($0) }
                }
                Stepper("Czas: \(minutes) min", value: $minutes, in: 1...60)
                Button("Dodaj") {
                    let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    modelContext.insert(
                        ReplacementActivity(title: trimmed, category: category, estimatedMinutes: minutes, isCustom: true)
                    )
                    try? modelContext.save()
                    title = ""
                }
            }

            Section("Lista") {
                ForEach(activities) { activity in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(activity.title)
                            .font(UnboundTheme.Typography.body)
                        Text("\(activity.category) · \(activity.estimatedMinutes) min · \(activity.timesUsed)x")
                            .font(UnboundTheme.Typography.caption)
                            .foregroundStyle(UnboundTheme.Colors.textSecondary)
                    }
                }
                .onDelete { offsets in
                    for idx in offsets {
                        modelContext.delete(activities[idx])
                    }
                    try? modelContext.save()
                }
            }
        }
        .navigationTitle("Czynności zastępcze")
    }
}

struct AccountabilityPartnerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [RecoveryProfile]

    let summary: StreakSummary

    @State private var contactName = ""
    @State private var selectedTemplateID = "checkin"
    @State private var customMessage = ""

    private var profile: RecoveryProfile? { profiles.first }

    var body: some View {
        Form {
            Section {
                Text("Wiadomości wysyłasz wyłącznie ręcznie przez systemowy Share Sheet.")
                    .font(UnboundTheme.Typography.footnote)
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            }

            Section("Partner") {
                TextField("Imię lub pseudonim (opcjonalnie)", text: $contactName)
                    .onChange(of: contactName) { _, newValue in
                        profile?.accountabilityContactName = newValue
                        try? modelContext.save()
                        refreshMessageFromTemplate()
                    }
            }

            Section("Szablon") {
                ForEach(CBTContentLibrary.accountabilityTemplates) { template in
                    Button {
                        selectedTemplateID = template.id
                        refreshMessageFromTemplate()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(template.label)
                                    .font(UnboundTheme.Typography.subheadline.weight(.medium))
                                    .foregroundStyle(UnboundTheme.Colors.textPrimary)
                                Text(template.description)
                                    .font(UnboundTheme.Typography.caption)
                                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
                            }
                            Spacer()
                            if selectedTemplateID == template.id {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(UnboundTheme.Colors.accent)
                            }
                        }
                    }
                }
            }

            Section("Wiadomość") {
                UnboundTextEditor(text: $customMessage, minHeight: 100)
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))

                ShareLink(item: customMessage) {
                    Label("Wyślij przez Share Sheet", systemImage: "square.and.arrow.up")
                }
            }
        }
        .navigationTitle("Partner odpowiedzialności")
        .onAppear {
            contactName = profile?.accountabilityContactName ?? ""
            if customMessage.isEmpty {
                refreshMessageFromTemplate()
            }
        }
    }

    private func refreshMessageFromTemplate() {
        guard let template = CBTContentLibrary.accountabilityTemplates.first(where: { $0.id == selectedTemplateID }) else {
            return
        }
        customMessage = template.buildMessage(
            contactName: contactName,
            streakDays: summary.currentStreakDays,
            totalCleanDays: summary.totalCleanDays
        )
    }
}
