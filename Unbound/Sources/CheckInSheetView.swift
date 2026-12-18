import SwiftData
import SwiftUI
import UnboundCore

struct DayEntrySheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let existingEntry: DayEntry?
    let initialDate: Date
    let initialIntensity: Int

    @State private var timestamp: Date = Date()
    @State private var intensity: Int
    @State private var note: String = ""

    @State private var showOptionalDetails = false
    @State private var includeMood = false
    @State private var mood: Int = 3
    @State private var includeSleep = false
    @State private var sleepHours: Double = 7.0
    @State private var sleepQuality: Int = 3
    @State private var selectedTriggers: Set<String> = []
    @State private var customTrigger: String = ""
    @State private var showDeleteConfirm = false

    private let moodLabels = [
        1: "Bardzo słaby",
        2: "Obniżony",
        3: "Neutralny",
        4: "Dobry",
        5: "Bardzo dobry"
    ]

    init(existingEntry: DayEntry? = nil, initialDate: Date = Date(), initialIntensity: Int = 0) {
        self.existingEntry = existingEntry
        self.initialDate = initialDate
        self.initialIntensity = min(max(initialIntensity, 0), 10)
        self._intensity = State(initialValue: min(max(initialIntensity, 0), 10))
    }

    private var intensityColor: Color {
        switch intensity {
        case 7...10: return UnboundTheme.Colors.destructive
        case 4...6: return UnboundTheme.Colors.warning
        default: return UnboundTheme.Colors.accent
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Czas") {
                    DatePicker(
                        "Godzina i data",
                        selection: $timestamp,
                        in: ...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                }

                Section {
                    HStack {
                        Text(CravingIntensityScale.label(for: intensity))
                            .font(UnboundTheme.Typography.body)
                        Spacer()
                        Text("\(intensity)/10")
                            .font(UnboundTheme.Typography.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(intensityColor)
                    }

                    Slider(
                        value: Binding(
                            get: { Double(intensity) },
                            set: { intensity = Int($0.rounded()) }
                        ),
                        in: 0...10,
                        step: 1
                    )
                    .tint(intensityColor)
                } header: {
                    Text("Nasilenie")
                }

                Section("Notatka (opcjonalnie)") {
                    UnboundTextEditor(text: $note, placeholder: "Np. brak pociągu, stres po pracy", minHeight: 88)
                        .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                }

                Section {
                    DisclosureGroup("Dodatkowe (wyzwalacze, nastrój, sen)", isExpanded: $showOptionalDetails) {
                        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.sm) {
                            FlowLayout(spacing: UnboundTheme.Spacing.sm) {
                                ForEach(CBTContentLibrary.defaultTriggers, id: \.self) { trigger in
                                    TagChip(title: trigger, isSelected: selectedTriggers.contains(trigger)) {
                                        if selectedTriggers.contains(trigger) {
                                            selectedTriggers.remove(trigger)
                                        } else {
                                            selectedTriggers.insert(trigger)
                                        }
                                    }
                                }
                            }
                            .padding(.vertical, UnboundTheme.Spacing.xs)

                            HStack {
                                TextField("Własny wyzwalacz", text: $customTrigger)
                                Button("Dodaj") {
                                    let trimmed = customTrigger.trimmingCharacters(in: .whitespacesAndNewlines)
                                    if !trimmed.isEmpty {
                                        selectedTriggers.insert(trimmed)
                                        customTrigger = ""
                                    }
                                }
                            }
                        }

                        Toggle("Zapisz nastrój", isOn: $includeMood)
                        if includeMood {
                            Picker("Nastrój", selection: $mood) {
                                ForEach(1...5, id: \.self) { level in
                                    Text("\(level) · \(moodLabels[level] ?? "")").tag(level)
                                }
                            }
                            .pickerStyle(.menu)
                        }

                        Toggle("Zapisz sen", isOn: $includeSleep)
                        if includeSleep {
                            HStack {
                                Text("Czas snu")
                                Spacer()
                                Text(String(format: "%.1f godz.", sleepHours))
                                    .monospacedDigit()
                                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
                            }
                            Slider(value: $sleepHours, in: 2...12, step: 0.5)
                                .tint(UnboundTheme.Colors.accent)

                            Stepper("Jakość snu: \(sleepQuality)/5", value: $sleepQuality, in: 1...5)
                        }
                    }
                }

                if existingEntry != nil {
                    Section {
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Label("Usuń wpis", systemImage: UnboundTheme.Icons.delete)
                        }
                    }
                }
            }
            .navigationTitle(existingEntry == nil ? "Nowy wpis" : "Edytuj wpis")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") { save() }
                        .fontWeight(.semibold)
                }
            }
            .onChange(of: timestamp) { _, newValue in
                let clamped = TodayDayFilter.clampedToNow(newValue, now: Date())
                if clamped != newValue {
                    timestamp = clamped
                }
            }
            .onAppear {
                if let existing = existingEntry {
                    timestamp = existing.timestamp
                    intensity = existing.intensity
                    note = existing.note
                    selectedTriggers = Set(existing.triggers)
                    if let existingMood = existing.mood {
                        includeMood = true
                        mood = existingMood
                    }
                    if let existingSleepHours = existing.sleepHours {
                        includeSleep = true
                        sleepHours = existingSleepHours
                        sleepQuality = existing.sleepQuality ?? 3
                    }
                    showOptionalDetails = !existing.triggers.isEmpty || includeMood || includeSleep
                } else {
                    timestamp = min(initialDate, Date())
                    intensity = initialIntensity
                }
            }
            .alert("Usunąć ten wpis?", isPresented: $showDeleteConfirm) {
                Button("Anuluj", role: .cancel) {}
                Button("Usuń", role: .destructive) {
                    deleteEntry()
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save() {
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeTimestamp = TodayDayFilter.clampedToNow(timestamp, now: Date())
        if let existing = existingEntry {
            existing.timestamp = safeTimestamp
            existing.intensity = intensity
            existing.note = trimmedNote
            existing.triggers = Array(selectedTriggers).sorted()
            existing.mood = includeMood ? mood : nil
            existing.sleepHours = includeSleep ? sleepHours : nil
            existing.sleepQuality = includeSleep ? sleepQuality : nil
        } else {
            let entry = DayEntry(
                timestamp: safeTimestamp,
                intensity: intensity,
                note: trimmedNote,
                triggers: Array(selectedTriggers).sorted(),
                mood: includeMood ? mood : nil,
                sleepHours: includeSleep ? sleepHours : nil,
                sleepQuality: includeSleep ? sleepQuality : nil
            )
            modelContext.insert(entry)
        }
        try? modelContext.save()
        AppBootstrapService.shared.syncSharedContainers(in: modelContext)
        dismiss()
    }

    private func deleteEntry() {
        guard let existing = existingEntry else { return }
        modelContext.delete(existing)
        try? modelContext.save()
        AppBootstrapService.shared.syncSharedContainers(in: modelContext)
        dismiss()
    }
}

struct RelapseSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let totalCleanDays: Int

    @State private var timestamp = Date()
    @State private var selectedTriggers: Set<String> = []
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Twoja historia i dotychczasowe \(totalCleanDays) czystych dni zostają zachowane.")
                        .font(UnboundTheme.Typography.subheadline)
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                }

                Section("Czas") {
                    DatePicker("Kiedy", selection: $timestamp, in: ...Date())
                }
                .onChange(of: timestamp) { _, newValue in
                    let clamped = TodayDayFilter.clampedToNow(newValue, now: Date())
                    if clamped != newValue {
                        timestamp = clamped
                    }
                }

                Section("Wyzwalacze") {
                    FlowLayout(spacing: UnboundTheme.Spacing.sm) {
                        ForEach(CBTContentLibrary.defaultTriggers, id: \.self) { trigger in
                            TagChip(title: trigger, isSelected: selectedTriggers.contains(trigger)) {
                                if selectedTriggers.contains(trigger) {
                                    selectedTriggers.remove(trigger)
                                } else {
                                    selectedTriggers.insert(trigger)
                                }
                            }
                        }
                    }
                    .padding(.vertical, UnboundTheme.Spacing.xs)
                }

                Section("Notatka (opcjonalnie)") {
                    UnboundTextEditor(text: $note, placeholder: "Co poprzedziło ten moment?", minHeight: 88)
                        .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                }
            }
            .navigationTitle("Odnotuj potknięcie")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") {
                        let entry = RelapseEntry(
                            timestamp: TodayDayFilter.clampedToNow(timestamp, now: Date()),
                            triggers: Array(selectedTriggers).sorted(),
                            note: note
                        )
                        modelContext.insert(entry)
                        try? modelContext.save()
                        AppBootstrapService.shared.syncSharedContainers(in: modelContext)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
