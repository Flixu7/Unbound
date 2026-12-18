import Foundation

public struct UnboundExportPayload: Codable, Sendable, Equatable {
    public struct ProfileExport: Codable, Sendable, Equatable {
        public let journeyStartDate: Date
        public let requireFaceID: Bool
        public let hideInAppSwitcher: Bool
        public let reminderEnabled: Bool
        public let reminderHour: Int
        public let reminderMinute: Int
        public let widgetDisplayTitle: String
    }

    public struct RelapseExport: Codable, Sendable, Equatable {
        public let timestamp: Date
        public let triggers: [String]
        public let note: String
    }

    public struct CheckInExport: Codable, Sendable, Equatable {
        public let date: Date
        public let mood: Int
        public let cravingStrength: Int
        public let sleepHours: Double
        public let sleepQuality: Int
        public let triggers: [String]
        public let note: String
    }

    public struct UrgeLogExport: Codable, Sendable, Equatable {
        public let timestamp: Date
        public let durationSeconds: Int
        public let completedTimer: Bool
        public let intensityBefore: Int
        public let intensityAfter: Int
        public let triggers: [String]
        public let strategyUsed: String
    }

    public struct ReasonExport: Codable, Sendable, Equatable {
        public let text: String
        public let isPinned: Bool
        public let createdAt: Date
    }

    public struct ActivityExport: Codable, Sendable, Equatable {
        public let title: String
        public let category: String
        public let estimatedMinutes: Int
        public let isCustom: Bool
        public let timesUsed: Int
    }

    public struct IfThenExport: Codable, Sendable, Equatable {
        public let triggerCondition: String
        public let actionPlan: String
        public let isActive: Bool
        public let timesUsed: Int
    }

    public struct BlockedDomainExport: Codable, Sendable, Equatable {
        public let domain: String
        public let isEnabled: Bool
        public let isDefault: Bool
    }

    public struct DayEntryExport: Codable, Sendable, Equatable {
        public let timestamp: Date
        public let intensity: Int
        public let note: String
        public let triggers: [String]
        public let mood: Int?
        public let sleepHours: Double?
        public let sleepQuality: Int?
    }

    public let schemaVersion: Int
    public let exportedAt: Date
    public let profile: ProfileExport?
    public let relapses: [RelapseExport]
    public let checkIns: [CheckInExport]
    public let dayEntries: [DayEntryExport]
    public let urgeLogs: [UrgeLogExport]
    public let reasons: [ReasonExport]
    public let activities: [ActivityExport]
    public let ifThenPlans: [IfThenExport]
    public let blockedDomains: [BlockedDomainExport]

    public init(
        schemaVersion: Int = 2,
        exportedAt: Date = Date(),
        profile: ProfileExport?,
        relapses: [RelapseExport],
        checkIns: [CheckInExport],
        dayEntries: [DayEntryExport] = [],
        urgeLogs: [UrgeLogExport],
        reasons: [ReasonExport],
        activities: [ActivityExport],
        ifThenPlans: [IfThenExport],
        blockedDomains: [BlockedDomainExport]
    ) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.profile = profile
        self.relapses = relapses
        self.checkIns = checkIns
        self.dayEntries = dayEntries
        self.urgeLogs = urgeLogs
        self.reasons = reasons
        self.activities = activities
        self.ifThenPlans = ifThenPlans
        self.blockedDomains = blockedDomains
    }
}

public struct DataExportManager {
    public init() {}

    public func makePayload(
        profile: RecoveryProfile?,
        relapses: [RelapseEntry],
        checkIns: [DailyCheckIn] = [],
        dayEntries: [DayEntry] = [],
        urgeLogs: [UrgeLog],
        reasons: [PersonalReason],
        activities: [ReplacementActivity],
        ifThenPlans: [IfThenPlan],
        blockedDomains: [BlockedDomainEntry],
        exportedAt: Date = Date()
    ) -> UnboundExportPayload {
        let profileExport = profile.map {
            UnboundExportPayload.ProfileExport(
                journeyStartDate: $0.journeyStartDate,
                requireFaceID: $0.requireFaceID,
                hideInAppSwitcher: $0.hideInAppSwitcher,
                reminderEnabled: $0.reminderEnabled,
                reminderHour: $0.reminderHour,
                reminderMinute: $0.reminderMinute,
                widgetDisplayTitle: $0.widgetDisplayTitle
            )
        }

        return UnboundExportPayload(
            schemaVersion: dayEntries.isEmpty && !checkIns.isEmpty ? 1 : 2,
            exportedAt: exportedAt,
            profile: profileExport,
            relapses: relapses.sorted(by: { $0.timestamp < $1.timestamp }).map {
                UnboundExportPayload.RelapseExport(
                    timestamp: $0.timestamp,
                    triggers: $0.triggers,
                    note: $0.note
                )
            },
            checkIns: checkIns.sorted(by: { $0.date < $1.date }).map {
                UnboundExportPayload.CheckInExport(
                    date: $0.date,
                    mood: $0.mood,
                    cravingStrength: $0.cravingStrength,
                    sleepHours: $0.sleepHours,
                    sleepQuality: $0.sleepQuality,
                    triggers: $0.triggers,
                    note: $0.note
                )
            },
            dayEntries: dayEntries.sorted(by: { $0.timestamp < $1.timestamp }).map {
                UnboundExportPayload.DayEntryExport(
                    timestamp: $0.timestamp,
                    intensity: $0.intensity,
                    note: $0.note,
                    triggers: $0.triggers,
                    mood: $0.mood,
                    sleepHours: $0.sleepHours,
                    sleepQuality: $0.sleepQuality
                )
            },
            urgeLogs: urgeLogs.sorted(by: { $0.timestamp < $1.timestamp }).map {
                UnboundExportPayload.UrgeLogExport(
                    timestamp: $0.timestamp,
                    durationSeconds: $0.durationSeconds,
                    completedTimer: $0.completedTimer,
                    intensityBefore: $0.intensityBefore,
                    intensityAfter: $0.intensityAfter,
                    triggers: $0.triggers,
                    strategyUsed: $0.strategyUsed
                )
            },
            reasons: reasons.sorted(by: { $0.createdAt < $1.createdAt }).map {
                UnboundExportPayload.ReasonExport(
                    text: $0.text,
                    isPinned: $0.isPinned,
                    createdAt: $0.createdAt
                )
            },
            activities: activities.map {
                UnboundExportPayload.ActivityExport(
                    title: $0.title,
                    category: $0.category,
                    estimatedMinutes: $0.estimatedMinutes,
                    isCustom: $0.isCustom,
                    timesUsed: $0.timesUsed
                )
            },
            ifThenPlans: ifThenPlans.map {
                UnboundExportPayload.IfThenExport(
                    triggerCondition: $0.triggerCondition,
                    actionPlan: $0.actionPlan,
                    isActive: $0.isActive,
                    timesUsed: $0.timesUsed
                )
            },
            blockedDomains: blockedDomains.map {
                UnboundExportPayload.BlockedDomainExport(
                    domain: $0.domain,
                    isEnabled: $0.isEnabled,
                    isDefault: $0.isDefault
                )
            }
        )
    }

    public func encodeJSON(_ payload: UnboundExportPayload) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(payload)
    }
}
