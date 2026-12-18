import SwiftData
import SwiftUI
import UnboundCore

@main
struct UnboundApp: App {
    let modelContainer: ModelContainer

    init() {
        let schema = Schema([
            RecoveryProfile.self,
            RelapseEntry.self,
            DayEntry.self,
            DailyCheckIn.self,
            UrgeLog.self,
            PersonalReason.self,
            ReplacementActivity.self,
            IfThenPlan.self,
            BlockedDomainEntry.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            modelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Nie udało się zainicjować lokalnej bazy danych SwiftData: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootContentView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(modelContainer)
    }
}

struct RootContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var profiles: [RecoveryProfile]

    @StateObject private var lockManager = BiometricLockManager()
    @State private var isInitialized = false
    @State private var selectedTab = 0
    @State private var didLockOnBackground = false
    @State private var showQuickEntrySheet = false
    @State private var showUrgeSurfing = false

    private var profile: RecoveryProfile? { profiles.first }

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                DashboardView(selectedTab: $selectedTab)
                .tabItem {
                    Label("Dziś", systemImage: UnboundTheme.Icons.today)
                }
                .tag(0)

                CalendarHistoryView()
                    .tabItem {
                        Label("Kalendarz", systemImage: UnboundTheme.Icons.calendar)
                    }
                    .tag(1)

                StatsView()
                    .tabItem {
                        Label("Statystyki", systemImage: UnboundTheme.Icons.stats)
                    }
                    .tag(2)

                ToolsHubView()
                    .tabItem {
                        Label("Narzędzia", systemImage: UnboundTheme.Icons.tools)
                    }
                    .tag(3)

                SettingsAndSupportView()
                    .tabItem {
                        Label("Więcej", systemImage: UnboundTheme.Icons.settings)
                    }
                    .tag(4)
            }
            .tint(UnboundTheme.Colors.accent)
            .toolbarBackground(UnboundTheme.Colors.background, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)

            if lockManager.isLocked {
                biometricLockOverlay
                    .transition(.opacity)
            }

            if shouldShowPrivacyShield {
                appSwitcherPrivacyShield
                    .transition(.opacity)
            }
        }
        .task {
            if !isInitialized {
                let seeded = AppBootstrapService.shared.ensureSeeded(in: modelContext)
                isInitialized = true
                lockManager.evaluateIfNeeded(requireFaceID: seeded.requireFaceID)
            }
            handlePendingAppIntent()
        }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
            handlePendingAppIntent()
        }
        .onOpenURL { url in
            guard url.scheme?.lowercased() == "unbound" else { return }
            let action = (url.host ?? url.path).lowercased()
            if action.contains("new") || action.contains("add") || action.contains("entry") {
                selectedTab = 0
                showQuickEntrySheet = true
            } else if action.contains("urge") || action.contains("craving") {
                selectedTab = 0
                showUrgeSurfing = true
            } else if action.contains("calendar") {
                selectedTab = 1
            } else if action.contains("stat") || action.contains("progress") {
                selectedTab = 2
            } else if action.contains("tool") {
                selectedTab = 3
            } else if action.contains("more") || action.contains("settings") {
                selectedTab = 4
            }
        }
        .fullScreenCover(isPresented: $showUrgeSurfing) {
            CravingSOSView()
        }
        .sheet(isPresented: $showQuickEntrySheet) {
            DayEntrySheetView()
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                if profile?.requireFaceID ?? false {
                    lockManager.isLocked = true
                    didLockOnBackground = true
                }
            case .active:
                if didLockOnBackground && lockManager.isLocked {
                    didLockOnBackground = false
                    Task {
                        await lockManager.unlock()
                    }
                }
            default:
                break
            }
        }
    }

    private var shouldShowPrivacyShield: Bool {
        guard profile?.hideInAppSwitcher ?? true else { return false }
        return scenePhase != .active
    }

    private func handlePendingAppIntent() {
        switch AppIntentActionStore.takePendingAction() {
        case .newEntry:
            selectedTab = 0
            showQuickEntrySheet = true
        case .urgeSurfing:
            selectedTab = 0
            showUrgeSurfing = true
        case nil:
            break
        }
    }

    private var biometricLockOverlay: some View {
        ZStack {
            UnboundTheme.Colors.background.ignoresSafeArea()
            VStack(spacing: UnboundTheme.Spacing.lg) {
                Image(systemName: UnboundTheme.Icons.privacy)
                    .font(.largeTitle)
                    .foregroundStyle(UnboundTheme.Colors.accent)
                Text("Aplikacja zablokowana")
                    .font(UnboundTheme.Typography.sectionTitle)
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)

                if let error = lockManager.lastError {
                    Text(error)
                        .font(UnboundTheme.Typography.caption)
                        .foregroundStyle(UnboundTheme.Colors.warning)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, UnboundTheme.Spacing.xl)
                }

                Button {
                    Task { await lockManager.unlock() }
                } label: {
                    Label("Odblokuj (\(lockManager.availableBiometryLabel()))", systemImage: "faceid")
                }
                .buttonStyle(UnboundPrimaryButtonStyle())
                .frame(maxWidth: 260)
            }
        }
    }

    private var appSwitcherPrivacyShield: some View {
        ZStack {
            UnboundTheme.Colors.background.ignoresSafeArea()
            Text("Unbound")
                .font(UnboundTheme.Typography.sectionTitle)
                .foregroundStyle(UnboundTheme.Colors.textSecondary)
        }
    }
}
