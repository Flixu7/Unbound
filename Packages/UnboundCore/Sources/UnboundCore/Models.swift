import Foundation
import SwiftData

/// Główne ustawienia i profil użytkownika (przechowywane wyłącznie lokalnie).
@Model
public final class RecoveryProfile {
    public var id: UUID
    public var journeyStartDate: Date
    public var createdAt: Date

    // Prywatność i bezpieczeństwo
    public var requireFaceID: Bool
    public var hideInAppSwitcher: Bool

    // Powiadomienia lokalne o neutralnej treści
    public var reminderEnabled: Bool
    public var reminderHour: Int
    public var reminderMinute: Int
    public var neutralNotificationTitle: String
    public var neutralNotificationBody: String

    // Partner odpowiedzialności (wyłącznie ręczne wysłanie przez share sheet)
    public var accountabilityContactName: String
    public var accountabilityMessageTemplate: String

    // Ustawienia widgetu (wyłącznie neutralne etykiety)
    public var widgetDisplayTitle: String

    // Flaga inicjalizacji domyślnych danych
    public var didSeedDefaults: Bool

    public init(
        id: UUID = UUID(),
        journeyStartDate: Date = Date(),
        createdAt: Date = Date(),
        requireFaceID: Bool = false,
        hideInAppSwitcher: Bool = true,
        reminderEnabled: Bool = false,
        reminderHour: Int = 21,
        reminderMinute: Int = 0,
        neutralNotificationTitle: String = "Wieczorna notatka",
        neutralNotificationBody: String = "Chwila na krótki zapis dzisiejszego dnia.",
        accountabilityContactName: String = "",
        accountabilityMessageTemplate: String = "Cześć, trzymam się planu i odzywam się na krótki meldunek. Jak u Ciebie mija dzień?",
        widgetDisplayTitle: String = "Postęp",
        didSeedDefaults: Bool = false
    ) {
        self.id = id
        self.journeyStartDate = journeyStartDate
        self.createdAt = createdAt
        self.requireFaceID = requireFaceID
        self.hideInAppSwitcher = hideInAppSwitcher
        self.reminderEnabled = reminderEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.neutralNotificationTitle = neutralNotificationTitle
        self.neutralNotificationBody = neutralNotificationBody
        self.accountabilityContactName = accountabilityContactName
        self.accountabilityMessageTemplate = accountabilityMessageTemplate
        self.widgetDisplayTitle = widgetDisplayTitle
        self.didSeedDefaults = didSeedDefaults
    }
}

/// Wpis o potknięciu / nawrocie. Nie kasuje historii ani łącznej liczby czystych dni.
@Model
public final class RelapseEntry {
    public var id: UUID
    public var timestamp: Date
    public var triggers: [String]
    public var note: String

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        triggers: [String] = [],
        note: String = ""
    ) {
        self.id = id
        self.timestamp = timestamp
        self.triggers = triggers
        self.note = note
    }
}

/// Poziom nasilenia głodu w skali 0–10 z opisową etykietą.
public enum CravingIntensityScale {
    public static func label(for intensity: Int) -> String {
        switch min(max(intensity, 0), 10) {
        case 0:
            return "Brak pociągu"
        case 1...3:
            return "Słaby"
        case 4...6:
            return "Umiarkowany"
        case 7...8:
            return "Silny"
        default:
            return "Bardzo silny"
        }
    }
}

/// Pojedynczy wpis z godziną (dowolna liczba wpisów w ciągu dnia).
@Model
public final class DayEntry {
    public var id: UUID
    public var timestamp: Date
    public var intensity: Int // 0..10
    public var note: String
    public var triggers: [String]
    public var mood: Int?
    public var sleepHours: Double?
    public var sleepQuality: Int?
    public var sourceCheckInID: UUID?
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        intensity: Int = 0,
        note: String = "",
        triggers: [String] = [],
        mood: Int? = nil,
        sleepHours: Double? = nil,
        sleepQuality: Int? = nil,
        sourceCheckInID: UUID? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.timestamp = timestamp
        self.intensity = min(max(intensity, 0), 10)
        self.note = note
        self.triggers = triggers
        self.mood = mood.map { min(max($0, 1), 5) }
        self.sleepHours = sleepHours.map { min(max($0, 0), 24) }
        self.sleepQuality = sleepQuality.map { min(max($0, 1), 5) }
        self.sourceCheckInID = sourceCheckInID
        self.createdAt = createdAt
    }
}

/// Bezstratna migracja starszych rekordów jednorazowego check-inu dziennego do wielokrotnych wpisów `DayEntry`.
public enum DailyCheckInMigrator {
    @discardableResult
    public static func migrateIfNeeded(in context: ModelContext) -> Int {
        let legacyCheckIns = (try? context.fetch(FetchDescriptor<DailyCheckIn>())) ?? []
        guard !legacyCheckIns.isEmpty else { return 0 }

        let existingEntries = (try? context.fetch(FetchDescriptor<DayEntry>())) ?? []
        let migratedIDs = Set(existingEntries.compactMap(\.sourceCheckInID))

        var insertedCount = 0
        for checkIn in legacyCheckIns where !migratedIDs.contains(checkIn.id) {
            let entry = DayEntry(
                timestamp: checkIn.date,
                intensity: checkIn.cravingStrength,
                note: checkIn.note,
                triggers: checkIn.triggers,
                mood: checkIn.mood,
                sleepHours: checkIn.sleepHours,
                sleepQuality: checkIn.sleepQuality,
                sourceCheckInID: checkIn.id,
                createdAt: checkIn.createdAt
            )
            context.insert(entry)
            insertedCount += 1
        }

        do {
            try context.save()
            for checkIn in legacyCheckIns {
                context.delete(checkIn)
            }
            try context.save()
            return insertedCount
        } catch {
            return 0
        }
    }
}

/// Starszy model dziennego check-inu (zachowany dla bezpiecznej migracji istniejących baz).
@Model
public final class DailyCheckIn {
    public var id: UUID
    public var date: Date
    public var mood: Int            // 1..5
    public var cravingStrength: Int // 0..10
    public var sleepHours: Double   // np. 7.5
    public var sleepQuality: Int    // 1..5
    public var triggers: [String]
    public var note: String
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        mood: Int = 3,
        cravingStrength: Int = 2,
        sleepHours: Double = 7.0,
        sleepQuality: Int = 3,
        triggers: [String] = [],
        note: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.mood = min(max(mood, 1), 5)
        self.cravingStrength = min(max(cravingStrength, 0), 10)
        self.sleepHours = min(max(sleepHours, 0), 24)
        self.sleepQuality = min(max(sleepQuality, 1), 5)
        self.triggers = triggers
        self.note = note
        self.createdAt = createdAt
    }
}

/// Zapis użycia narzędzia kryzysowego "Mam głód".
@Model
public final class UrgeLog {
    public var id: UUID
    public var timestamp: Date
    public var durationSeconds: Int
    public var completedTimer: Bool
    public var intensityBefore: Int
    public var intensityAfter: Int
    public var triggers: [String]
    public var strategyUsed: String

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        durationSeconds: Int = 0,
        completedTimer: Bool = false,
        intensityBefore: Int = 7,
        intensityAfter: Int = 3,
        triggers: [String] = [],
        strategyUsed: String = "Urge surfing"
    ) {
        self.id = id
        self.timestamp = timestamp
        self.durationSeconds = durationSeconds
        self.completedTimer = completedTimer
        self.intensityBefore = min(max(intensityBefore, 0), 10)
        self.intensityAfter = min(max(intensityAfter, 0), 10)
        self.triggers = triggers
        self.strategyUsed = strategyUsed
    }
}

/// Osobisty powód zmiany użytkownika.
@Model
public final class PersonalReason {
    public var id: UUID
    public var text: String
    public var isPinned: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        text: String,
        isPinned: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.text = text
        self.isPinned = isPinned
        self.createdAt = createdAt
    }
}

/// Czynność zastępcza na moment pojawienia się głodu.
@Model
public final class ReplacementActivity {
    public var id: UUID
    public var title: String
    public var category: String
    public var estimatedMinutes: Int
    public var isCustom: Bool
    public var timesUsed: Int

    public init(
        id: UUID = UUID(),
        title: String,
        category: String = "Ruch",
        estimatedMinutes: Int = 5,
        isCustom: Bool = false,
        timesUsed: Int = 0
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.estimatedMinutes = estimatedMinutes
        self.isCustom = isCustom
        self.timesUsed = timesUsed
    }
}

/// Plan implementacji "Jeśli X, to Y".
@Model
public final class IfThenPlan {
    public var id: UUID
    public var triggerCondition: String
    public var actionPlan: String
    public var isActive: Bool
    public var timesUsed: Int
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        triggerCondition: String,
        actionPlan: String,
        isActive: Bool = true,
        timesUsed: Int = 0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.triggerCondition = triggerCondition
        self.actionPlan = actionPlan
        self.isActive = isActive
        self.timesUsed = timesUsed
        self.createdAt = createdAt
    }
}

/// Wpis domeny dla Safari Content Blockera.
@Model
public final class BlockedDomainEntry {
    public var id: UUID
    public var domain: String
    public var isEnabled: Bool
    public var isDefault: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        domain: String,
        isEnabled: Bool = true,
        isDefault: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.domain = domain
        self.isEnabled = isEnabled
        self.isDefault = isDefault
        self.createdAt = createdAt
    }
}
