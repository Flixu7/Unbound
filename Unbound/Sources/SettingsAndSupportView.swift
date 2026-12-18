import SwiftData
import SwiftUI
import UIKit
import UnboundCore
import UniformTypeIdentifiers
import UserNotifications

struct SettingsAndSupportView: View {
    @Query private var profiles: [RecoveryProfile]
    @Query private var domains: [BlockedDomainEntry]

    private var profile: RecoveryProfile? { profiles.first }

    var body: some View {
        NavigationStack {
            List {
                Section("Ochrona i prywatność") {
                    NavigationLink {
                        SafariBlockerSettingsView()
                    } label: {
                        UnboundRowLabel(
                            title: "Blokada Safari i DNS",
                            subtitle: "Aktywne domeny: \(domains.filter(\.isEnabled).count)",
                            systemImage: UnboundTheme.Icons.blocker
                        )
                    }

                    NavigationLink {
                        PrivacyAndDataView()
                    } label: {
                        UnboundRowLabel(
                            title: "Prywatność i dane",
                            subtitle: (profile?.requireFaceID ?? false) ? "Blokada włączona" : "Eksport, blokada, czyszczenie",
                            systemImage: UnboundTheme.Icons.privacy
                        )
                    }
                }

                Section("Dyskrecja") {
                    NavigationLink {
                        NotificationsSettingsView()
                    } label: {
                        UnboundRowLabel(
                            title: "Powiadomienia",
                            subtitle: (profile?.reminderEnabled ?? false)
                                ? String(format: "Codziennie o %02d:%02d", profile?.reminderHour ?? 21, profile?.reminderMinute ?? 0)
                                : "Wyłączone",
                            systemImage: UnboundTheme.Icons.notifications
                        )
                    }

                    NavigationLink {
                        WidgetSettingsView()
                    } label: {
                        UnboundRowLabel(
                            title: "Widget ekranu głównego",
                            subtitle: profile?.widgetDisplayTitle ?? "Postęp",
                            systemImage: UnboundTheme.Icons.widget
                        )
                    }
                }

                Section("Pomoc") {
                    NavigationLink {
                        HelpAndCrisisView()
                    } label: {
                        UnboundRowLabel(
                            title: "Wsparcie i numery kryzysowe",
                            subtitle: "Psychoterapeuta, 112, 800 70 2222",
                            systemImage: UnboundTheme.Icons.help,
                            iconTint: UnboundTheme.Colors.destructive
                        )
                    }
                }

                Section {
                    Text("Dane zapisywane wyłącznie lokalnie na urządzeniu, bez połączenia z siecią i analityki.")
                        .font(UnboundTheme.Typography.footnote)
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                } header: {
                    Text("Informacje")
                }
            }
            .navigationTitle("Więcej")
        }
    }
}

struct SafariBlockerSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BlockedDomainEntry.createdAt, order: .reverse) private var domains: [BlockedDomainEntry]

    @State private var newDomainInput = ""
    @State private var domainError: String?
    @State private var blockerEnabledState: Bool?
    @State private var statusMessage: String?

    private let builder = ContentBlockerRulesBuilder()

    var body: some View {
        List {
            Section("Stan w Safari") {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(stateTitle)
                            .font(UnboundTheme.Typography.sectionTitle)
                            .foregroundStyle(stateColor)
                        Text(ContentBlockerService.shared.resolvedExtensionBundleID)
                            .font(UnboundTheme.Typography.caption.monospaced())
                            .foregroundStyle(UnboundTheme.Colors.textSecondary)
                    }
                    Spacer()
                    Button("Odśwież") {
                        Task { await reloadAndCheckState() }
                    }
                    .buttonStyle(.bordered)
                }

                if let statusMessage {
                    Text(statusMessage)
                        .font(UnboundTheme.Typography.caption)
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                }
            }

            Section("Dodaj domenę") {
                HStack {
                    TextField("example.com", text: $newDomainInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    Button("Dodaj") {
                        addDomain()
                    }
                }
                if let domainError {
                    Text(domainError)
                        .font(UnboundTheme.Typography.caption)
                        .foregroundStyle(UnboundTheme.Colors.destructive)
                }
            }

            Section("Domena (\(domains.count))") {
                ForEach(domains) { entry in
                    Toggle(entry.domain, isOn: Binding(
                        get: { entry.isEnabled },
                        set: { enabled in
                            entry.isEnabled = enabled
                            try? modelContext.save()
                            AppBootstrapService.shared.syncSharedContainers(in: modelContext)
                            Task { await reloadAndCheckState() }
                        }
                    ))
                    .font(UnboundTheme.Typography.subheadline.monospaced())
                }
                .onDelete { offsets in
                    for idx in offsets {
                        modelContext.delete(domains[idx])
                    }
                    try? modelContext.save()
                    AppBootstrapService.shared.syncSharedContainers(in: modelContext)
                    Task { await reloadAndCheckState() }
                }
            }

            Section("Konfiguracja i ograniczenia") {
                instructionStep(
                    number: "1",
                    title: "Rozszerzenie Safari",
                    body: "Ustawienia → Aplikacje → Safari → Rozszerzenia → włącz „Unbound Content Blocker”."
                )
                instructionStep(
                    number: "2",
                    title: "Czas przed ekranem",
                    body: "Ustawienia → Czas przed ekranem → Ograniczaj treść i prywatność → Treści w internecie → Ogranicz witryny dla dorosłych."
                )
                instructionStep(
                    number: "3",
                    title: "DNS 1.1.1.3",
                    body: "W Wi-Fi ustaw ręczny DNS na 1.1.1.3 i 1.0.0.3 (w LTE/5G wymagany jest profil DoH)."
                )
                Text("Blokada Safari działa tylko w Safari. W LiveContainer rozszerzenia systemowe nie są rejestrowane.")
                    .font(UnboundTheme.Typography.footnote)
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            }
        }
        .navigationTitle("Blokada Safari i DNS")
        .task {
            await refreshStateOnly()
        }
    }

    private var stateTitle: String {
        switch blockerEnabledState {
        case .some(true): return "Włączone w Safari"
        case .some(false): return "Wyłączone w Safari"
        case .none: return "Sprawdź stan w Safari"
        }
    }

    private var stateColor: Color {
        switch blockerEnabledState {
        case .some(true): return UnboundTheme.Colors.accent
        case .some(false): return UnboundTheme.Colors.warning
        case .none: return UnboundTheme.Colors.textSecondary
        }
    }

    private func addDomain() {
        domainError = nil
        do {
            let normalized = try builder.normalizeDomain(newDomainInput)
            if domains.contains(where: { $0.domain == normalized }) {
                domainError = "Ta domena jest już na liście."
                return
            }
            modelContext.insert(BlockedDomainEntry(domain: normalized, isEnabled: true, isDefault: false))
            try? modelContext.save()
            AppBootstrapService.shared.syncSharedContainers(in: modelContext)
            newDomainInput = ""
            Task { await reloadAndCheckState() }
        } catch {
            domainError = error.localizedDescription
        }
    }

    private func reloadAndCheckState() async {
        AppBootstrapService.shared.syncSharedContainers(in: modelContext)
        do {
            try await ContentBlockerService.shared.reloadBlocker()
            statusMessage = "Reguły zaktualizowane."
        } catch {
            statusMessage = "Nie udało się przeładować reguł (\(error.localizedDescription))."
        }
        await refreshStateOnly()
    }

    private func refreshStateOnly() async {
        switch await ContentBlockerService.shared.fetchState() {
        case .success(let isEnabled):
            blockerEnabledState = isEnabled
        case .failure:
            blockerEnabledState = nil
        }
    }

    private func instructionStep(number: String, title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
            Text("\(number). \(title)")
                .font(UnboundTheme.Typography.subheadline.weight(.semibold))
            Text(body)
                .font(UnboundTheme.Typography.caption)
                .foregroundStyle(UnboundTheme.Colors.textSecondary)
        }
        .padding(.vertical, 2)
    }
}

struct NotificationsSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [RecoveryProfile]

    @State private var enabled = false
    @State private var reminderTime = Date()
    @State private var title = "Wieczorna notatka"
    @State private var bodyText = "Chwila na krótki zapis dzisiejszego dnia."
    @State private var feedbackMessage: String?

    private var profile: RecoveryProfile? { profiles.first }

    var body: some View {
        Form {
            Section {
                Text("Powiadomienia lokalne mają neutralną treść i działają offline.")
                    .font(UnboundTheme.Typography.footnote)
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            }

            Section("Harmonogram") {
                Toggle("Codzienne przypomnienie", isOn: $enabled)
                    .onChange(of: enabled) { _, newValue in
                        if newValue {
                            Task { await enableAndSchedule() }
                        } else {
                            saveAndCancel()
                        }
                    }

                DatePicker("Godzina", selection: $reminderTime, displayedComponents: .hourAndMinute)
                    .disabled(!enabled)
                    .onChange(of: reminderTime) { _, _ in
                        if enabled {
                            Task { await enableAndSchedule() }
                        }
                    }
            }

            Section("Szablony") {
                ForEach(CBTContentLibrary.neutralNotificationPresets) { preset in
                    Button {
                        title = preset.title
                        bodyText = preset.body
                        if enabled {
                            Task { await enableAndSchedule() }
                        } else {
                            saveTextsOnly()
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(preset.title)
                                .font(UnboundTheme.Typography.subheadline.weight(.medium))
                                .foregroundStyle(UnboundTheme.Colors.textPrimary)
                            Text(preset.body)
                                .font(UnboundTheme.Typography.caption)
                                .foregroundStyle(UnboundTheme.Colors.textSecondary)
                        }
                    }
                }
            }

            Section("Własna treść") {
                TextField("Tytuł", text: $title)
                TextField("Treść", text: $bodyText)
                Button("Zapisz treść") {
                    if enabled {
                        Task { await enableAndSchedule() }
                    } else {
                        saveTextsOnly()
                    }
                }
            }

            if let feedbackMessage {
                Section {
                    Text(feedbackMessage)
                        .font(UnboundTheme.Typography.caption)
                        .foregroundStyle(UnboundTheme.Colors.accent)
                }
            }
        }
        .navigationTitle("Powiadomienia")
        .onAppear {
            guard let profile else { return }
            enabled = profile.reminderEnabled
            title = profile.neutralNotificationTitle
            bodyText = profile.neutralNotificationBody
            var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
            comps.hour = profile.reminderHour
            comps.minute = profile.reminderMinute
            reminderTime = Calendar.current.date(from: comps) ?? Date()
        }
    }

    private func enableAndSchedule() async {
        let granted = await LocalNotificationScheduler.shared.requestAuthorization()
        guard granted else {
            enabled = false
            profile?.reminderEnabled = false
            try? modelContext.save()
            feedbackMessage = "Brak zgody na powiadomienia w systemie iOS."
            return
        }

        let comps = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        let h = comps.hour ?? 21
        let m = comps.minute ?? 0

        profile?.reminderEnabled = true
        profile?.reminderHour = h
        profile?.reminderMinute = m
        profile?.neutralNotificationTitle = title
        profile?.neutralNotificationBody = bodyText
        try? modelContext.save()

        do {
            try await LocalNotificationScheduler.shared.scheduleDailyReminder(
                hour: h,
                minute: m,
                title: title,
                body: bodyText
            )
            feedbackMessage = String(format: "Zaplanowano o %02d:%02d.", h, m)
        } catch {
            feedbackMessage = "Błąd planowania: \(error.localizedDescription)"
        }
    }

    private func saveAndCancel() {
        profile?.reminderEnabled = false
        try? modelContext.save()
        Task {
            await LocalNotificationScheduler.shared.cancelAll()
            feedbackMessage = "Wyłączono."
        }
    }

    private func saveTextsOnly() {
        profile?.neutralNotificationTitle = title
        profile?.neutralNotificationBody = bodyText
        try? modelContext.save()
        feedbackMessage = "Zapisano treść."
    }
}

struct WidgetSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [RecoveryProfile]
    @Query(sort: \RelapseEntry.timestamp, order: .reverse) private var relapses: [RelapseEntry]

    private var profile: RecoveryProfile? { profiles.first }

    private var currentStreakDays: Int {
        StreakCalculator().calculate(
            journeyStartDate: profile?.journeyStartDate ?? Date(),
            relapseDates: relapses.map(\.timestamp),
            now: Date(),
            calendar: .current
        ).currentStreakDays
    }

    var body: some View {
        Form {
            Section("Podgląd") {
                VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
                    Text(profile?.widgetDisplayTitle ?? "Postęp")
                        .font(UnboundTheme.Typography.caption.weight(.medium))
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                    Text("\(currentStreakDays) \(currentStreakDays == 1 ? "dzień" : "dni")")
                        .font(UnboundTheme.Typography.metricValue)
                        .monospacedDigit()
                        .foregroundStyle(UnboundTheme.Colors.accent)
                }
                .padding(.vertical, UnboundTheme.Spacing.xs)
            }

            Section("Etykieta") {
                FlowLayout(spacing: UnboundTheme.Spacing.sm) {
                    ForEach(SharedWidgetSnapshot.neutralLabels, id: \.self) { label in
                        TagChip(
                            title: label,
                            isSelected: (profile?.widgetDisplayTitle ?? "Postęp") == label
                        ) {
                            profile?.widgetDisplayTitle = label
                            try? modelContext.save()
                            AppBootstrapService.shared.syncSharedContainers(in: modelContext)
                        }
                    }
                }
                .padding(.vertical, UnboundTheme.Spacing.xs)
            }

            Section("Ograniczenia LiveContainer") {
                Text("Gdy uruchamiasz aplikację wewnątrz LiveContainer, systemowy widget WidgetKit nie może działać. iOS SpringBoard rejestruje wyłącznie rozszerzenia (.appex) statycznie zainstalowane i podpisane jako osobne App ID w natywnej aplikacji hosta oraz współdzielące systemowy App Group.")
                    .font(UnboundTheme.Typography.footnote)
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)

                VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
                    Text("Alternatywy")
                        .font(UnboundTheme.Typography.subheadline.weight(.semibold))
                    Text("• Osobny sideload (SideStore / AltStore): instalacja poza LiveContainer rejestruje widget i App Group.")
                    Text("• Skróty Apple (Shortcuts): akcja „Launch App” LiveContainer na ekranie głównym lub schemat unbound://new-entry przy instalacji standalone.")
                    Text("• Web Clip: skrót ekranu głównego otwierający adres unbound://new-entry (poza LiveContainer).")
                }
                .font(UnboundTheme.Typography.caption)
                .foregroundStyle(UnboundTheme.Colors.textSecondary)
                .padding(.vertical, UnboundTheme.Spacing.xs)
            }

            Section("App Group") {
                if let activeGroup = AppBootstrapService.shared.activeAppGroupID {
                    Text(activeGroup)
                        .font(UnboundTheme.Typography.caption.monospaced())
                        .foregroundStyle(UnboundTheme.Colors.accent)
                } else {
                    Text("Kontener App Group nie jest aktywny.")
                        .font(UnboundTheme.Typography.footnote)
                        .foregroundStyle(UnboundTheme.Colors.warning)
                }
            }
        }
        .navigationTitle("Widget")
    }
}

struct ExportJSONDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct PrivacyAndDataView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [RecoveryProfile]
    @Query private var relapses: [RelapseEntry]
    @Query private var dayEntries: [DayEntry]
    @Query private var checkIns: [DailyCheckIn]
    @Query private var urgeLogs: [UrgeLog]
    @Query private var reasons: [PersonalReason]
    @Query private var activities: [ReplacementActivity]
    @Query private var plans: [IfThenPlan]
    @Query private var domains: [BlockedDomainEntry]

    @State private var showExporter = false
    @State private var exportDoc = ExportJSONDocument(data: Data())
    @State private var exportURL: URL?
    @State private var showDeleteFirstConfirm = false
    @State private var showDeleteSecondConfirm = false
    @State private var statusBanner: String?

    private var profile: RecoveryProfile? { profiles.first }
    private let lockManager = BiometricLockManager()

    var body: some View {
        Form {
            Section("Blokada dostępu") {
                Toggle("Wymagaj \(lockManager.availableBiometryLabel()) przy starcie", isOn: Binding(
                    get: { profile?.requireFaceID ?? false },
                    set: { value in
                        profile?.requireFaceID = value
                        try? modelContext.save()
                    }
                ))

                Toggle("Ukryj zawartość w przełączniku aplikacji", isOn: Binding(
                    get: { profile?.hideInAppSwitcher ?? true },
                    set: { value in
                        profile?.hideInAppSwitcher = value
                        try? modelContext.save()
                    }
                ))
            }

            Section("Kopia zapasowa (JSON)") {
                Button {
                    prepareExport()
                    showExporter = true
                } label: {
                    Label("Zapisz do Plików", systemImage: "arrow.down.doc")
                }

                if let exportURL {
                    ShareLink(item: exportURL) {
                        Label("Udostępnij plik", systemImage: "square.and.arrow.up")
                    }
                }
            }

            Section("Usuwanie danych") {
                Button(role: .destructive) {
                    showDeleteFirstConfirm = true
                } label: {
                    Label("Usuń wszystkie dane", systemImage: UnboundTheme.Icons.delete)
                }
            }

            if let statusBanner {
                Section {
                    Text(statusBanner)
                        .font(UnboundTheme.Typography.caption)
                        .foregroundStyle(UnboundTheme.Colors.accent)
                }
            }
        }
        .navigationTitle("Prywatność i dane")
        .onAppear {
            prepareExport()
        }
        .fileExporter(
            isPresented: $showExporter,
            document: exportDoc,
            contentType: .json,
            defaultFilename: "unbound-kopia"
        ) { result in
            switch result {
            case .success:
                statusBanner = "Plik JSON zapisany."
            case .failure(let error):
                statusBanner = "Eksport przerwany: \(error.localizedDescription)"
            }
        }
        .alert("Usunąć wszystkie dane?", isPresented: $showDeleteFirstConfirm) {
            Button("Anuluj", role: .cancel) {}
            Button("Kontynuuj", role: .destructive) {
                showDeleteSecondConfirm = true
            }
        } message: {
            Text("Spowoduje to trwałe usunięcie całej historii i ustawień z tego urządzenia.")
        }
        .alert("Potwierdź trwałe usunięcie", isPresented: $showDeleteSecondConfirm) {
            Button("Anuluj", role: .cancel) {}
            Button("Usuń wszystko", role: .destructive) {
                Task {
                    await AppBootstrapService.shared.wipeAllData(in: modelContext)
                    statusBanner = "Wszystkie dane zostały usunięte."
                }
            }
        } message: {
            Text("Tej operacji nie można cofnąć.")
        }
    }

    private func prepareExport() {
        let manager = DataExportManager()
        let payload = manager.makePayload(
            profile: profile,
            relapses: relapses,
            checkIns: checkIns,
            dayEntries: dayEntries,
            urgeLogs: urgeLogs,
            reasons: reasons,
            activities: activities,
            ifThenPlans: plans,
            blockedDomains: domains
        )
        guard let data = try? manager.encodeJSON(payload) else { return }
        exportDoc = ExportJSONDocument(data: data)

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("unbound-kopia.json")
        if (try? data.write(to: url, options: .atomic)) != nil {
            exportURL = url
        }
    }
}

struct HelpAndCrisisView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        List {
            Section("Kiedy skonsultować się ze specjalistą") {
                Text("Kontakt z psychoterapeutą lub seksuologiem jest wskazany, gdy nawyk eskaluje mimo prób ograniczenia, wpływa na sen, pracę lub relacje, albo służy tłumieniu lęku i obniżonego nastroju.")
                    .font(UnboundTheme.Typography.subheadline)
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            }

            Section("Numery wsparcia (Polska)") {
                crisisCallRow(
                    numberDisplay: "800 70 2222",
                    dialNumber: "800702222",
                    title: "Centrum Wsparcia w kryzysie psychicznym",
                    subtitle: "Bezpłatny, całodobowy (24/7)"
                )

                crisisCallRow(
                    numberDisplay: "112",
                    dialNumber: "112",
                    title: "Numer alarmowy",
                    subtitle: "Bezpośrednie zagrożenie życia lub zdrowia"
                )
            }
        }
        .navigationTitle("Pomoc")
    }

    private func crisisCallRow(
        numberDisplay: String,
        dialNumber: String,
        title: String,
        subtitle: String
    ) -> some View {
        Button {
            if let url = URL(string: "tel://\(dialNumber)") {
                openURL(url)
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(numberDisplay)
                        .font(UnboundTheme.Typography.sectionTitle.monospacedDigit())
                        .foregroundStyle(UnboundTheme.Colors.textPrimary)
                    Text(title)
                        .font(UnboundTheme.Typography.subheadline)
                        .foregroundStyle(UnboundTheme.Colors.textPrimary)
                    Text(subtitle)
                        .font(UnboundTheme.Typography.caption)
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                }
                Spacer()
                Image(systemName: "phone")
                    .foregroundStyle(UnboundTheme.Colors.accent)
            }
        }
    }
}
