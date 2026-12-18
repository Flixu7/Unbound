import AppIntents
import Foundation

struct QuickEntryIntent: AppIntent {
    static var title: LocalizedStringResource = "Nowy wpis"
    static var description = IntentDescription("Otwiera szybki formularz wpisu w Unbound.")
    static var openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        AppIntentActionStore.request(.newEntry)
        return .result()
    }
}

struct UrgeSurfingIntent: AppIntent {
    static var title: LocalizedStringResource = "Mam głód"
    static var description = IntentDescription("Otwiera falę głodu w Unbound.")
    static var openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        AppIntentActionStore.request(.urgeSurfing)
        return .result()
    }
}

struct UnboundShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: QuickEntryIntent(),
            phrases: ["Nowy wpis w \(.applicationName)", "Dodaj wpis w \(.applicationName)"],
            shortTitle: "Nowy wpis",
            systemImageName: "plus.circle"
        )
        AppShortcut(
            intent: UrgeSurfingIntent(),
            phrases: ["Otwórz falę w \(.applicationName)", "Potrzebuję pomocy w \(.applicationName)"],
            shortTitle: "Mam głód",
            systemImageName: "water.waves"
        )
    }
}

enum AppIntentActionStore {
    enum Action: String {
        case newEntry
        case urgeSurfing
    }

    private static let key = "pendingAppIntentAction"

    static func request(_ action: Action) {
        UserDefaults.standard.set(action.rawValue, forKey: key)
    }

    static func takePendingAction() -> Action? {
        guard let rawValue = UserDefaults.standard.string(forKey: key),
              let action = Action(rawValue: rawValue) else {
            return nil
        }
        UserDefaults.standard.removeObject(forKey: key)
        return action
    }
}
