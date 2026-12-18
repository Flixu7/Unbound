import Foundation

public struct ContentBlockerRule: Codable, Sendable, Equatable {
    public struct Trigger: Codable, Sendable, Equatable {
        public let urlFilter: String
        public let loadType: [String]?

        enum CodingKeys: String, CodingKey {
            case urlFilter = "url-filter"
            case loadType = "load-type"
        }

        public init(urlFilter: String, loadType: [String]? = nil) {
            self.urlFilter = urlFilter
            self.loadType = loadType
        }
    }

    public struct Action: Codable, Sendable, Equatable {
        public let type: String

        public init(type: String = "block") {
            self.type = type
        }
    }

    public let trigger: Trigger
    public let action: Action

    public init(trigger: Trigger, action: Action = Action()) {
        self.trigger = trigger
        self.action = action
    }
}

public enum DomainValidationError: Error, LocalizedError, Equatable {
    case empty
    case invalidFormat

    public var errorDescription: String? {
        switch self {
        case .empty:
            return "Wpisz nazwę domeny, np. example.com."
        case .invalidFormat:
            return "Nieprawidłowy format domeny. Podaj samą domenę, np. example.com."
        }
    }
}

public struct ContentBlockerRulesBuilder {
    public init() {}

    /// Domyślna lista domen do blokowania w Safari (w pełni edytowalna przez użytkownika).
    public static let defaultDomains: [String] = [
        "pornhub.com",
        "xvideos.com",
        "xnxx.com",
        "xhamster.com",
        "redtube.com",
        "youporn.com",
        "onlyfans.com",
        "chaturbate.com",
        "stripchat.com",
        "bongacams.com",
        "spankbang.com",
        "eporner.com",
        "rule34.xxx"
    ]

    /// Normalizuje wpis użytkownika (usuwa protokół, ścieżkę, port i prefiks `www.`) i waliduje domenę.
    public func normalizeDomain(_ rawInput: String) throws -> String {
        var trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else {
            throw DomainValidationError.empty
        }

        if let schemeRange = trimmed.range(of: "://") {
            trimmed = String(trimmed[schemeRange.upperBound...])
        }
        if let slashIndex = trimmed.firstIndex(of: "/") {
            trimmed = String(trimmed[..<slashIndex])
        }
        if let queryIndex = trimmed.firstIndex(of: "?") {
            trimmed = String(trimmed[..<queryIndex])
        }
        if let colonIndex = trimmed.firstIndex(of: ":") {
            trimmed = String(trimmed[..<colonIndex])
        }
        if trimmed.hasPrefix("www.") {
            trimmed.removeFirst(4)
        }
        trimmed = trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "."))

        // Podstawowa walidacja hosta (etykiety oddzielone kropką, dozwolone a-z, 0-9, myślnik)
        let labels = trimmed.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count >= 2 else {
            throw DomainValidationError.invalidFormat
        }
        let allowedChars = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789-")
        for label in labels {
            guard !label.isEmpty,
                  !label.hasPrefix("-"),
                  !label.hasSuffix("-"),
                  label.unicodeScalars.allSatisfy({ allowedChars.contains($0) }) else {
                throw DomainValidationError.invalidFormat
            }
        }
        guard let tld = labels.last, tld.count >= 2 else {
            throw DomainValidationError.invalidFormat
        }

        return trimmed
    }

    /// Buduje listę reguł Safari Content Blocker dla podanych domen (z pominięciem duplikatów).
    public func buildRules(for domains: [String]) -> [ContentBlockerRule] {
        var seen = Set<String>()
        var rules: [ContentBlockerRule] = []

        for raw in domains {
            guard let normalized = try? normalizeDomain(raw), !seen.contains(normalized) else {
                continue
            }
            seen.insert(normalized)

            let escapedDomain = NSRegularExpression.escapedPattern(for: normalized)
            // Dopasowuje domenę główną oraz subdomeny (np. m.example.com)
            let pattern = "^https?://([^/]+\\.)?\(escapedDomain)([:/?#]|$)"
            rules.append(
                ContentBlockerRule(
                    trigger: ContentBlockerRule.Trigger(urlFilter: pattern),
                    action: ContentBlockerRule.Action(type: "block")
                )
            )
        }

        // Safari odrzuca całkowicie pusty plik reguł; dodajemy bezpieczną regułę techniczną.
        if rules.isEmpty {
            rules.append(
                ContentBlockerRule(
                    trigger: ContentBlockerRule.Trigger(urlFilter: "^https?://nonexistent\\.unbound\\.invalid([:/?#]|$)"),
                    action: ContentBlockerRule.Action(type: "block")
                )
            )
        }

        return rules
    }

    /// Serializuje reguły do formatu JSON wymaganego przez `SFContentBlockerRequestHandler`.
    public func buildJSONData(for domains: [String]) throws -> Data {
        let rules = buildRules(for: domains)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(rules)
    }
}
