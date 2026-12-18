import Foundation

/// Neutralny zestaw danych przekazywany do Widgetu przez App Group.
/// Nie zawiera żadnych słów zdradzających cel aplikacji.
public struct SharedWidgetSnapshot: Codable, Sendable, Equatable {
    public let currentStreakDays: Int
    public let longestStreakDays: Int
    public let totalCleanDays: Int
    public let widgetLabel: String
    public let updatedAt: Date
    public let latestEntryTimestamp: Date?
    public let latestEntryIntensity: Int?
    public let latestEntryNote: String?

    public static let neutralLabels: [String] = [
        "Postęp",
        "Licznik",
        "Seria",
        "Balans",
        "Dni"
    ]

    public init(
        currentStreakDays: Int,
        longestStreakDays: Int,
        totalCleanDays: Int,
        widgetLabel: String = "Postęp",
        updatedAt: Date = Date(),
        latestEntryTimestamp: Date? = nil,
        latestEntryIntensity: Int? = nil,
        latestEntryNote: String? = nil
    ) {
        self.currentStreakDays = currentStreakDays
        self.longestStreakDays = longestStreakDays
        self.totalCleanDays = totalCleanDays
        self.widgetLabel = widgetLabel.isEmpty ? "Postęp" : widgetLabel
        self.updatedAt = updatedAt
        self.latestEntryTimestamp = latestEntryTimestamp
        self.latestEntryIntensity = latestEntryIntensity
        self.latestEntryNote = latestEntryNote
    }

    public static var placeholder: SharedWidgetSnapshot {
        SharedWidgetSnapshot(
            currentStreakDays: 0,
            longestStreakDays: 0,
            totalCleanDays: 0,
            widgetLabel: "Postęp"
        )
    }
}

public enum AppGroupConstants {
    public static let defaultAppGroupID = "group.com.unbound.app"
    public static let defaultContentBlockerBundleID = "com.unbound.app.contentblocker"
    public static let widgetSnapshotFileName = "widget_snapshot.json"
    public static let blockerRulesFileName = "blockerList.json"
    public static let widgetSnapshotDefaultsKey = "unbound_widget_snapshot_v1"
}

public struct AppGroupResolver {
    public init() {}

    /// Wyznacza bazowy identyfikator aplikacji (odcinając sufiks rozszerzenia `.widget` lub `.contentblocker`).
    public static func baseAppBundleID(from bundleIdentifier: String?) -> String? {
        guard let bundleID = bundleIdentifier, !bundleID.isEmpty else { return nil }
        for suffix in [".widget", ".contentblocker"] {
            if bundleID.hasSuffix(suffix) {
                return String(bundleID.dropLast(suffix.count))
            }
        }
        return bundleID
    }

    /// Lista kandydatów na App Group ID, wspierająca także re-signing w SideStore (zmianę prefixu/sufiksu bundle ID).
    public static func candidateGroupIDs(bundle: Bundle = .main) -> [String] {
        var candidates: [String] = []

        if let infoGroup = bundle.object(forInfoDictionaryKey: "AppGroupIdentifier") as? String,
           !infoGroup.isEmpty {
            candidates.append(infoGroup)
        }
        if let baseID = baseAppBundleID(from: bundle.bundleIdentifier) {
            let derived = "group.\(baseID)"
            if !candidates.contains(derived) {
                candidates.append(derived)
            }
        }
        if !candidates.contains(AppGroupConstants.defaultAppGroupID) {
            candidates.append(AppGroupConstants.defaultAppGroupID)
        }
        return candidates
    }

    /// Zwraca pierwszy dostępny kontener App Group dla aplikacji/rozszerzenia.
    public static func activeContainerURL(
        fileManager: FileManager = .default,
        bundle: Bundle = .main
    ) -> (groupID: String, url: URL)? {
        for groupID in candidateGroupIDs(bundle: bundle) {
            if let url = fileManager.containerURL(forSecurityApplicationGroupIdentifier: groupID) {
                return (groupID, url)
            }
        }
        return nil
    }

    /// Dynamicznie wyszukuje `CFBundleIdentifier` osadzonego rozszerzenia Safari Content Blocker (również po re-signie).
    public static func resolveContentBlockerBundleIdentifier(
        bundle: Bundle = .main,
        fileManager: FileManager = .default
    ) -> String {
        if let pluginsURL = bundle.builtInPlugInsURL,
           let contents = try? fileManager.contentsOfDirectory(at: pluginsURL, includingPropertiesForKeys: nil) {
            for pluginURL in contents where pluginURL.pathExtension == "appex" {
                let infoURL = pluginURL.appendingPathComponent("Info.plist")
                if let dict = NSDictionary(contentsOf: infoURL),
                   let bundleID = dict["CFBundleIdentifier"] as? String {
                    let nsExtension = dict["NSExtension"] as? [String: Any]
                    let pointID = nsExtension?["NSExtensionPointIdentifier"] as? String
                    if pointID == "com.apple.Safari.content-blocker" || bundleID.contains("contentblocker") {
                        return bundleID
                    }
                }
            }
        }
        if let baseID = baseAppBundleID(from: bundle.bundleIdentifier) {
            return "\(baseID).contentblocker"
        }
        return AppGroupConstants.defaultContentBlockerBundleID
    }
}

public final class SharedDataBridge {
    private let fileManager: FileManager
    private let bundle: Bundle
    private let fallbackDirectory: URL?

    public init(
        fileManager: FileManager = .default,
        bundle: Bundle = .main,
        fallbackDirectory: URL? = nil
    ) {
        self.fileManager = fileManager
        self.bundle = bundle
        self.fallbackDirectory = fallbackDirectory
    }

    public var isAppGroupAvailable: Bool {
        AppGroupResolver.activeContainerURL(fileManager: fileManager, bundle: bundle) != nil
    }

    public var activeAppGroupIdentifier: String? {
        AppGroupResolver.activeContainerURL(fileManager: fileManager, bundle: bundle)?.groupID
    }

    private func storageDirectoryURL() -> URL {
        if let resolved = AppGroupResolver.activeContainerURL(fileManager: fileManager, bundle: bundle) {
            return resolved.url
        }
        if let fallbackDirectory {
            return fallbackDirectory
        }
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let dir = appSupport.appendingPathComponent("UnboundSharedFallback", isDirectory: true)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func sharedDefaults() -> UserDefaults {
        if let groupID = activeAppGroupIdentifier,
           let suite = UserDefaults(suiteName: groupID) {
            return suite
        }
        return .standard
    }

    // MARK: - Widget Snapshot

    public func saveWidgetSnapshot(_ snapshot: SharedWidgetSnapshot) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(snapshot)

        let fileURL = storageDirectoryURL().appendingPathComponent(AppGroupConstants.widgetSnapshotFileName)
        try data.write(to: fileURL, options: .atomic)
        sharedDefaults().set(data, forKey: AppGroupConstants.widgetSnapshotDefaultsKey)
    }

    public func loadWidgetSnapshot() -> SharedWidgetSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let fileURL = storageDirectoryURL().appendingPathComponent(AppGroupConstants.widgetSnapshotFileName)
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? decoder.decode(SharedWidgetSnapshot.self, from: data) {
            return decoded
        }

        if let data = sharedDefaults().data(forKey: AppGroupConstants.widgetSnapshotDefaultsKey),
           let decoded = try? decoder.decode(SharedWidgetSnapshot.self, from: data) {
            return decoded
        }

        return .placeholder
    }

    // MARK: - Safari Content Blocker Rules

    public var blockerRulesFileURL: URL {
        storageDirectoryURL().appendingPathComponent(AppGroupConstants.blockerRulesFileName)
    }

    public func saveBlockerRules(for domains: [String]) throws {
        let builder = ContentBlockerRulesBuilder()
        let data = try builder.buildJSONData(for: domains)
        try data.write(to: blockerRulesFileURL, options: .atomic)
    }

    public func blockerRulesDataIfPresent() -> Data? {
        try? Data(contentsOf: blockerRulesFileURL)
    }

    public func clearAllSharedData() {
        let dir = storageDirectoryURL()
        let files = [
            AppGroupConstants.widgetSnapshotFileName,
            AppGroupConstants.blockerRulesFileName
        ]
        for name in files {
            try? fileManager.removeItem(at: dir.appendingPathComponent(name))
        }
        sharedDefaults().removeObject(forKey: AppGroupConstants.widgetSnapshotDefaultsKey)
    }
}
