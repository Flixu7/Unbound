import Foundation
import LocalAuthentication
import SafariServices
import SwiftData
import UIKit
import UnboundCore
import UserNotifications
import WidgetKit

@MainActor
final class AppBootstrapService {
    static let shared = AppBootstrapService()
    private let bridge = SharedDataBridge()
    private let streakCalculator = StreakCalculator()

    private init() {}

    func ensureSeeded(in context: ModelContext) -> RecoveryProfile {
        let descriptor = FetchDescriptor<RecoveryProfile>()
        let profiles = (try? context.fetch(descriptor)) ?? []
        let profile: RecoveryProfile
        if let existing = profiles.first {
            profile = existing
        } else {
            let created = RecoveryProfile()
            context.insert(created)
            profile = created
        }

        if !profile.didSeedDefaults {
            let existingActivities = (try? context.fetch(FetchDescriptor<ReplacementActivity>())) ?? []
            if existingActivities.isEmpty {
                for template in CBTContentLibrary.defaultActivities {
                    context.insert(
                        ReplacementActivity(
                            title: template.title,
                            category: template.category,
                            estimatedMinutes: template.estimatedMinutes,
                            isCustom: false
                        )
                    )
                }
            }

            let existingPlans = (try? context.fetch(FetchDescriptor<IfThenPlan>())) ?? []
            if existingPlans.isEmpty {
                for template in CBTContentLibrary.defaultIfThenTemplates {
                    context.insert(
                        IfThenPlan(
                            triggerCondition: template.triggerCondition,
                            actionPlan: template.actionPlan,
                            isActive: true
                        )
                    )
                }
            }

            let existingDomains = (try? context.fetch(FetchDescriptor<BlockedDomainEntry>())) ?? []
            if existingDomains.isEmpty {
                for domain in ContentBlockerRulesBuilder.defaultDomains {
                    context.insert(
                        BlockedDomainEntry(
                            domain: domain,
                            isEnabled: true,
                            isDefault: true
                        )
                    )
                }
            }

            profile.didSeedDefaults = true
            try? context.save()
        }

        _ = DailyCheckInMigrator.migrateIfNeeded(in: context)
        syncSharedContainers(in: context)
        return profile
    }

    func syncSharedContainers(in context: ModelContext) {
        let profile = ((try? context.fetch(FetchDescriptor<RecoveryProfile>())) ?? []).first
        let relapses = (try? context.fetch(FetchDescriptor<RelapseEntry>())) ?? []
        let domains = (try? context.fetch(FetchDescriptor<BlockedDomainEntry>())) ?? []
        var latestDescriptor = FetchDescriptor<DayEntry>(
            sortBy: [SortDescriptor(\DayEntry.timestamp, order: .reverse)]
        )
        latestDescriptor.fetchLimit = 1
        let latestEntry = ((try? context.fetch(latestDescriptor)) ?? []).first

        let startDate = profile?.journeyStartDate ?? Date()
        let label = profile?.widgetDisplayTitle ?? "Postęp"
        let summary = streakCalculator.calculate(
            journeyStartDate: startDate,
            relapseDates: relapses.map(\.timestamp),
            now: Date(),
            calendar: .current
        )

        let trimmedNote = latestEntry?.note.trimmingCharacters(in: .whitespacesAndNewlines)
        let snapshot = SharedWidgetSnapshot(
            currentStreakDays: summary.currentStreakDays,
            longestStreakDays: summary.longestStreakDays,
            totalCleanDays: summary.totalCleanDays,
            widgetLabel: label,
            updatedAt: Date(),
            latestEntryTimestamp: latestEntry?.timestamp,
            latestEntryIntensity: latestEntry?.intensity,
            latestEntryNote: (trimmedNote?.isEmpty == false) ? trimmedNote : nil
        )
        try? bridge.saveWidgetSnapshot(snapshot)

        let enabledDomains = domains.filter(\.isEnabled).map(\.domain)
        try? bridge.saveBlockerRules(for: enabledDomains)

        WidgetCenter.shared.reloadAllTimelines()
    }

    func wipeAllData(in context: ModelContext) async {
        do {
            try context.delete(model: RelapseEntry.self)
            try context.delete(model: DayEntry.self)
            try context.delete(model: DailyCheckIn.self)
            try context.delete(model: UrgeLog.self)
            try context.delete(model: PersonalReason.self)
            try context.delete(model: ReplacementActivity.self)
            try context.delete(model: IfThenPlan.self)
            try context.delete(model: BlockedDomainEntry.self)
            try context.delete(model: RecoveryProfile.self)
            try context.save()
        } catch {
            // Ignorujemy częściowe błędy czyszczenia i wymuszamy re-inicjalizację
        }

        bridge.clearAllSharedData()
        await LocalNotificationScheduler.shared.cancelAll()
        _ = ensureSeeded(in: context)
        try? await ContentBlockerService.shared.reloadBlocker()
    }

    var isAppGroupActive: Bool {
        bridge.isAppGroupAvailable
    }

    var activeAppGroupID: String? {
        bridge.activeAppGroupIdentifier
    }
}

@MainActor
final class BiometricLockManager: ObservableObject {
    @Published var isLocked: Bool = false
    @Published var lastError: String?

    func evaluateIfNeeded(requireFaceID: Bool) {
        guard requireFaceID else {
            isLocked = false
            return
        }
        isLocked = true
        Task {
            await unlock()
        }
    }

    func unlock() async {
        let context = LAContext()
        context.localizedCancelTitle = "Anuluj"
        var authError: NSError?

        let policy: LAPolicy = .deviceOwnerAuthentication
        guard context.canEvaluatePolicy(policy, error: &authError) else {
            lastError = authError?.localizedDescription ?? "Uwierzytelnianie biometryczne lub kodem nie jest skonfigurowane na tym urządzeniu."
            return
        }

        do {
            let success = try await context.evaluatePolicy(
                policy,
                localizedReason: "Odblokuj dostęp do aplikacji Unbound."
            )
            if success {
                isLocked = false
                lastError = nil
            }
        } catch {
            lastError = "Nie udało się potwierdzić tożsamości. Spróbuj ponownie."
        }
    }

    func availableBiometryLabel() -> String {
        let context = LAContext()
        var error: NSError?
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        switch context.biometryType {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        case .opticID:
            return "Optic ID"
        default:
            return "Kod urządzenia"
        }
    }
}

@MainActor
final class LocalNotificationScheduler {
    static let shared = LocalNotificationScheduler()
    private let reminderIdentifier = "unbound.daily.neutral.reminder"

    private init() {}

    func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            return false
        }
    }

    func scheduleDailyReminder(hour: Int, minute: Int, title: String, body: String) async throws {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [reminderIdentifier])

        let content = UNMutableNotificationContent()
        content.title = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Wieczorna notatka" : title
        content.body = body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Chwila na krótki zapis dzisiejszego dnia." : body
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.hour = min(max(hour, 0), 23)
        dateComponents.minute = min(max(minute, 0), 59)

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: reminderIdentifier, content: content, trigger: trigger)
        try await center.add(request)
    }

    func cancelAll() async {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [reminderIdentifier])
    }
}

@MainActor
final class ContentBlockerService {
    static let shared = ContentBlockerService()

    private init() {}

    var resolvedExtensionBundleID: String {
        AppGroupResolver.resolveContentBlockerBundleIdentifier()
    }

    func reloadBlocker() async throws {
        let identifier = resolvedExtensionBundleID
        try await SFContentBlockerManager.reloadContentBlocker(withIdentifier: identifier)
    }

    func fetchState() async -> Result<Bool, Error> {
        let identifier = resolvedExtensionBundleID
        do {
            let state = try await SFContentBlockerManager.stateOfContentBlocker(withIdentifier: identifier)
            return .success(state.isEnabled)
        } catch {
            return .failure(error)
        }
    }
}
