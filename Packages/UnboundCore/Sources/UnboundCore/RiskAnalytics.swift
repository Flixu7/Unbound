import Foundation

public enum TimeOfDayBucket: String, CaseIterable, Sendable, Codable, Identifiable {
    case morning   // 06:00 - 11:59
    case afternoon // 12:00 - 17:59
    case evening   // 18:00 - 21:59
    case night     // 22:00 - 05:59

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .morning: return "Rano (6–12)"
        case .afternoon: return "Popołudnie (12–18)"
        case .evening: return "Wieczór (18–22)"
        case .night: return "Noc (22–6)"
        }
    }

    public var shortName: String {
        switch self {
        case .morning: return "Rano"
        case .afternoon: return "Popoł."
        case .evening: return "Wieczór"
        case .night: return "Noc"
        }
    }

    public static func from(hour: Int) -> TimeOfDayBucket {
        switch hour {
        case 6..<12: return .morning
        case 12..<18: return .afternoon
        case 18..<22: return .evening
        default: return .night
        }
    }
}

public enum WeekdaySlot: Int, CaseIterable, Sendable, Codable, Identifiable {
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7
    case sunday = 1

    public var id: Int { rawValue }

    public var displayName: String {
        switch self {
        case .monday: return "Poniedziałek"
        case .tuesday: return "Wtorek"
        case .wednesday: return "Środa"
        case .thursday: return "Czwartek"
        case .friday: return "Piątek"
        case .saturday: return "Sobota"
        case .sunday: return "Niedziela"
        }
    }

    public var shortName: String {
        switch self {
        case .monday: return "Pon"
        case .tuesday: return "Wt"
        case .wednesday: return "Śr"
        case .thursday: return "Czw"
        case .friday: return "Pt"
        case .saturday: return "Sob"
        case .sunday: return "Nd"
        }
    }

    public static var orderedMondayFirst: [WeekdaySlot] {
        [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]
    }
}

public struct RiskEventSample: Sendable, Equatable {
    public let timestamp: Date
    public let weight: Double
    public let triggers: [String]

    public init(timestamp: Date, weight: Double = 1.0, triggers: [String] = []) {
        self.timestamp = timestamp
        self.weight = weight
        self.triggers = triggers
    }
}

public struct DayEntrySample: Sendable, Equatable {
    public let timestamp: Date
    public let intensity: Int
    public let mood: Int?
    public let sleepHours: Double?
    public let sleepQuality: Int?
    public let triggers: [String]

    public init(
        timestamp: Date,
        intensity: Int,
        mood: Int? = nil,
        sleepHours: Double? = nil,
        sleepQuality: Int? = nil,
        triggers: [String] = []
    ) {
        self.timestamp = timestamp
        self.intensity = intensity
        self.mood = mood
        self.sleepHours = sleepHours
        self.sleepQuality = sleepQuality
        self.triggers = triggers
    }
}

public struct DailyAggregatedStat: Sendable, Identifiable, Equatable {
    public let day: Date
    public let entryCount: Int
    public let averageIntensity: Double
    public let peakIntensity: Int
    public let minIntensity: Int
    public let latestEntryTimestamp: Date
    public let averageMood: Double?
    public let averageSleepHours: Double?

    public var id: Date { day }

    public init(
        day: Date,
        entryCount: Int,
        averageIntensity: Double,
        peakIntensity: Int,
        minIntensity: Int,
        latestEntryTimestamp: Date,
        averageMood: Double? = nil,
        averageSleepHours: Double? = nil
    ) {
        self.day = day
        self.entryCount = entryCount
        self.averageIntensity = averageIntensity
        self.peakIntensity = peakIntensity
        self.minIntensity = minIntensity
        self.latestEntryTimestamp = latestEntryTimestamp
        self.averageMood = averageMood
        self.averageSleepHours = averageSleepHours
    }
}

public struct CheckInSample: Sendable, Equatable {
    public let date: Date
    public let mood: Int
    public let cravingStrength: Int
    public let sleepHours: Double
    public let sleepQuality: Int
    public let triggers: [String]

    public init(
        date: Date,
        mood: Int,
        cravingStrength: Int,
        sleepHours: Double,
        sleepQuality: Int,
        triggers: [String]
    ) {
        self.date = date
        self.mood = mood
        self.cravingStrength = cravingStrength
        self.sleepHours = sleepHours
        self.sleepQuality = sleepQuality
        self.triggers = triggers
    }
}

public struct TriggerStat: Sendable, Identifiable, Equatable {
    public let trigger: String
    public let count: Int
    public let share: Double

    public var id: String { trigger }
}

public struct TimeOfDayRiskStat: Sendable, Identifiable, Equatable {
    public let bucket: TimeOfDayBucket
    public let riskScore: Double
    public let eventCount: Int

    public var id: TimeOfDayBucket { bucket }
}

public struct WeekdayRiskStat: Sendable, Identifiable, Equatable {
    public let weekday: WeekdaySlot
    public let riskScore: Double
    public let eventCount: Int

    public var id: WeekdaySlot { weekday }
}

public struct RiskAnalyticsReport: Sendable, Equatable {
    public let topTriggers: [TriggerStat]
    public let timeOfDayStats: [TimeOfDayRiskStat]
    public let weekdayStats: [WeekdayRiskStat]
    public let highestRiskTimeOfDay: TimeOfDayBucket?
    public let highestRiskWeekday: WeekdaySlot?
    public let averageMood: Double?
    public let averageCraving: Double?
    public let averageDailyPeakCraving: Double?
    public let averageSleepHours: Double?
    public let totalRiskEvents: Int
    public let totalCheckIns: Int
    public let totalLoggedDays: Int
    public let dailyStats: [DailyAggregatedStat]

    public init(
        topTriggers: [TriggerStat],
        timeOfDayStats: [TimeOfDayRiskStat],
        weekdayStats: [WeekdayRiskStat],
        highestRiskTimeOfDay: TimeOfDayBucket?,
        highestRiskWeekday: WeekdaySlot?,
        averageMood: Double?,
        averageCraving: Double?,
        averageDailyPeakCraving: Double? = nil,
        averageSleepHours: Double?,
        totalRiskEvents: Int,
        totalCheckIns: Int,
        totalLoggedDays: Int = 0,
        dailyStats: [DailyAggregatedStat] = []
    ) {
        self.topTriggers = topTriggers
        self.timeOfDayStats = timeOfDayStats
        self.weekdayStats = weekdayStats
        self.highestRiskTimeOfDay = highestRiskTimeOfDay
        self.highestRiskWeekday = highestRiskWeekday
        self.averageMood = averageMood
        self.averageCraving = averageCraving
        self.averageDailyPeakCraving = averageDailyPeakCraving
        self.averageSleepHours = averageSleepHours
        self.totalRiskEvents = totalRiskEvents
        self.totalCheckIns = totalCheckIns
        self.totalLoggedDays = totalLoggedDays
        self.dailyStats = dailyStats
    }
}

public struct RiskAnalyticsEngine {
    public init() {}

    /// Agreguje dowolną liczbę wpisów dziennych per dzień kalendarzowy.
    public func aggregateByDay(
        entries: [DayEntrySample],
        calendar: Calendar = .current
    ) -> [DailyAggregatedStat] {
        guard !entries.isEmpty else { return [] }

        let grouped = Dictionary(grouping: entries) { entry in
            calendar.startOfDay(for: entry.timestamp)
        }

        return grouped.keys.sorted().compactMap { day in
            guard let items = grouped[day], !items.isEmpty else { return nil }
            let intensities = items.map(\.intensity)
            let avgIntensity = Double(intensities.reduce(0, +)) / Double(items.count)
            let peak = intensities.max() ?? 0
            let minVal = intensities.min() ?? 0
            let latest = items.map(\.timestamp).max() ?? day

            let moods = items.compactMap(\.mood)
            let avgMood = moods.isEmpty ? nil : Double(moods.reduce(0, +)) / Double(moods.count)

            let sleeps = items.compactMap(\.sleepHours)
            let avgSleep = sleeps.isEmpty ? nil : sleeps.reduce(0.0, +) / Double(sleeps.count)

            return DailyAggregatedStat(
                day: day,
                entryCount: items.count,
                averageIntensity: avgIntensity,
                peakIntensity: peak,
                minIntensity: minVal,
                latestEntryTimestamp: latest,
                averageMood: avgMood,
                averageSleepHours: avgSleep
            )
        }
    }

    public func analyze(
        relapses: [RelapseEntry],
        urgeLogs: [UrgeLog],
        dayEntries: [DayEntry],
        legacyCheckIns: [DailyCheckIn] = [],
        calendar: Calendar = .current
    ) -> RiskAnalyticsReport {
        var samples: [RiskEventSample] = []

        for entry in relapses {
            samples.append(RiskEventSample(timestamp: entry.timestamp, weight: 2.0, triggers: entry.triggers))
        }
        for urge in urgeLogs {
            let weight = urge.intensityBefore >= 7 ? 1.5 : 1.0
            samples.append(RiskEventSample(timestamp: urge.timestamp, weight: weight, triggers: urge.triggers))
        }

        var entrySamples = dayEntries.map {
            DayEntrySample(
                timestamp: $0.timestamp,
                intensity: $0.intensity,
                mood: $0.mood,
                sleepHours: $0.sleepHours,
                sleepQuality: $0.sleepQuality,
                triggers: $0.triggers
            )
        }
        for checkIn in legacyCheckIns {
            entrySamples.append(
                DayEntrySample(
                    timestamp: checkIn.date,
                    intensity: checkIn.cravingStrength,
                    mood: checkIn.mood,
                    sleepHours: checkIn.sleepHours,
                    sleepQuality: checkIn.sleepQuality,
                    triggers: checkIn.triggers
                )
            )
        }

        return analyzeDayEntries(riskEvents: samples, dayEntries: entrySamples, calendar: calendar)
    }

    public func analyzeDayEntries(
        riskEvents: [RiskEventSample],
        dayEntries: [DayEntrySample],
        calendar: Calendar = .current
    ) -> RiskAnalyticsReport {
        var expandedRiskEvents = riskEvents
        for entry in dayEntries where entry.intensity >= 5 {
            expandedRiskEvents.append(
                RiskEventSample(
                    timestamp: entry.timestamp,
                    weight: Double(entry.intensity) / 10.0,
                    triggers: entry.triggers
                )
            )
        }

        var triggerCounts: [String: Int] = [:]
        var bucketScores: [TimeOfDayBucket: Double] = [:]
        var bucketCounts: [TimeOfDayBucket: Int] = [:]
        var weekdayScores: [WeekdaySlot: Double] = [:]
        var weekdayCounts: [WeekdaySlot: Int] = [:]

        for event in expandedRiskEvents {
            for rawTrigger in event.triggers {
                let trigger = rawTrigger.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trigger.isEmpty else { continue }
                triggerCounts[trigger, default: 0] += 1
            }

            let hour = calendar.component(.hour, from: event.timestamp)
            let bucket = TimeOfDayBucket.from(hour: hour)
            bucketScores[bucket, default: 0] += event.weight
            bucketCounts[bucket, default: 0] += 1

            let weekdayRaw = calendar.component(.weekday, from: event.timestamp)
            if let slot = WeekdaySlot(rawValue: weekdayRaw) {
                weekdayScores[slot, default: 0] += event.weight
                weekdayCounts[slot, default: 0] += 1
            }
        }

        for entry in dayEntries where entry.intensity < 5 {
            for rawTrigger in entry.triggers {
                let trigger = rawTrigger.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trigger.isEmpty else { continue }
                triggerCounts[trigger, default: 0] += 1
            }
        }

        let totalTriggerMentions = triggerCounts.values.reduce(0, +)
        let topTriggers: [TriggerStat] = triggerCounts
            .map { key, count in
                TriggerStat(
                    trigger: key,
                    count: count,
                    share: totalTriggerMentions > 0 ? Double(count) / Double(totalTriggerMentions) : 0
                )
            }
            .sorted {
                if $0.count != $1.count { return $0.count > $1.count }
                return $0.trigger < $1.trigger
            }

        let timeStats = TimeOfDayBucket.allCases.map { bucket in
            TimeOfDayRiskStat(
                bucket: bucket,
                riskScore: bucketScores[bucket, default: 0],
                eventCount: bucketCounts[bucket, default: 0]
            )
        }

        let weekdayStats = WeekdaySlot.orderedMondayFirst.map { slot in
            WeekdayRiskStat(
                weekday: slot,
                riskScore: weekdayScores[slot, default: 0],
                eventCount: weekdayCounts[slot, default: 0]
            )
        }

        let highestTime = timeStats
            .filter { $0.riskScore > 0 }
            .max(by: { $0.riskScore < $1.riskScore })?.bucket

        let highestWeekday = weekdayStats
            .filter { $0.riskScore > 0 }
            .max(by: { $0.riskScore < $1.riskScore })?.weekday

        let dailyStats = aggregateByDay(entries: dayEntries, calendar: calendar)

        let avgCraving: Double?
        let avgPeakCraving: Double?
        if dailyStats.isEmpty {
            avgCraving = nil
            avgPeakCraving = nil
        } else {
            let count = Double(dailyStats.count)
            avgCraving = dailyStats.reduce(0.0) { $0 + $1.averageIntensity } / count
            avgPeakCraving = Double(dailyStats.reduce(0) { $0 + $1.peakIntensity }) / count
        }

        let dayMoods = dailyStats.compactMap(\.averageMood)
        let avgMood = dayMoods.isEmpty ? nil : dayMoods.reduce(0.0, +) / Double(dayMoods.count)

        let daySleeps = dailyStats.compactMap(\.averageSleepHours)
        let avgSleep = daySleeps.isEmpty ? nil : daySleeps.reduce(0.0, +) / Double(daySleeps.count)

        return RiskAnalyticsReport(
            topTriggers: topTriggers,
            timeOfDayStats: timeStats,
            weekdayStats: weekdayStats,
            highestRiskTimeOfDay: highestTime,
            highestRiskWeekday: highestWeekday,
            averageMood: avgMood,
            averageCraving: avgCraving,
            averageDailyPeakCraving: avgPeakCraving,
            averageSleepHours: avgSleep,
            totalRiskEvents: expandedRiskEvents.count,
            totalCheckIns: dayEntries.count,
            totalLoggedDays: dailyStats.count,
            dailyStats: dailyStats
        )
    }

    /// Zachowana kompatybilność wsteczna dla starszych testów i wywołań opartych o `DailyCheckIn`.
    public func analyze(
        relapses: [RelapseEntry],
        urgeLogs: [UrgeLog],
        checkIns: [DailyCheckIn],
        calendar: Calendar = .current
    ) -> RiskAnalyticsReport {
        analyze(relapses: relapses, urgeLogs: urgeLogs, dayEntries: [], legacyCheckIns: checkIns, calendar: calendar)
    }

    public func analyzeSamples(
        riskEvents: [RiskEventSample],
        checkIns: [CheckInSample],
        calendar: Calendar = .current
    ) -> RiskAnalyticsReport {
        var triggerCounts: [String: Int] = [:]
        var bucketScores: [TimeOfDayBucket: Double] = [:]
        var bucketCounts: [TimeOfDayBucket: Int] = [:]
        var weekdayScores: [WeekdaySlot: Double] = [:]
        var weekdayCounts: [WeekdaySlot: Int] = [:]

        // Zbieramy wyzwalacze ze wszystkich zdarzeń ryzyka i check-inów
        for event in riskEvents {
            for rawTrigger in event.triggers {
                let trigger = rawTrigger.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trigger.isEmpty else { continue }
                triggerCounts[trigger, default: 0] += 1
            }

            let hour = calendar.component(.hour, from: event.timestamp)
            let bucket = TimeOfDayBucket.from(hour: hour)
            bucketScores[bucket, default: 0] += event.weight
            bucketCounts[bucket, default: 0] += 1

            let weekdayRaw = calendar.component(.weekday, from: event.timestamp)
            if let slot = WeekdaySlot(rawValue: weekdayRaw) {
                weekdayScores[slot, default: 0] += event.weight
                weekdayCounts[slot, default: 0] += 1
            }
        }

        for checkIn in checkIns {
            for rawTrigger in checkIn.triggers {
                let trigger = rawTrigger.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trigger.isEmpty else { continue }
                triggerCounts[trigger, default: 0] += 1
            }

            // Wysoki głód w check-inie również wpływa na ocenę ryzyka dnia tygodnia
            if checkIn.cravingStrength >= 6 {
                let weekdayRaw = calendar.component(.weekday, from: checkIn.date)
                if let slot = WeekdaySlot(rawValue: weekdayRaw) {
                    let weight = Double(checkIn.cravingStrength) / 10.0
                    weekdayScores[slot, default: 0] += weight
                    weekdayCounts[slot, default: 0] += 1
                }
            }
        }

        let totalTriggerMentions = triggerCounts.values.reduce(0, +)
        let topTriggers: [TriggerStat] = triggerCounts
            .map { key, count in
                TriggerStat(
                    trigger: key,
                    count: count,
                    share: totalTriggerMentions > 0 ? Double(count) / Double(totalTriggerMentions) : 0
                )
            }
            .sorted {
                if $0.count != $1.count { return $0.count > $1.count }
                return $0.trigger < $1.trigger
            }

        let timeStats = TimeOfDayBucket.allCases.map { bucket in
            TimeOfDayRiskStat(
                bucket: bucket,
                riskScore: bucketScores[bucket, default: 0],
                eventCount: bucketCounts[bucket, default: 0]
            )
        }

        let weekdayStats = WeekdaySlot.orderedMondayFirst.map { slot in
            WeekdayRiskStat(
                weekday: slot,
                riskScore: weekdayScores[slot, default: 0],
                eventCount: weekdayCounts[slot, default: 0]
            )
        }

        let highestTime = timeStats
            .filter { $0.riskScore > 0 }
            .max(by: { $0.riskScore < $1.riskScore })?.bucket

        let highestWeekday = weekdayStats
            .filter { $0.riskScore > 0 }
            .max(by: { $0.riskScore < $1.riskScore })?.weekday

        let avgMood: Double?
        let avgCraving: Double?
        let avgSleep: Double?
        if checkIns.isEmpty {
            avgMood = nil
            avgCraving = nil
            avgSleep = nil
        } else {
            let count = Double(checkIns.count)
            avgMood = Double(checkIns.reduce(0) { $0 + $1.mood }) / count
            avgCraving = Double(checkIns.reduce(0) { $0 + $1.cravingStrength }) / count
            avgSleep = checkIns.reduce(0.0) { $0 + $1.sleepHours } / count
        }

        return RiskAnalyticsReport(
            topTriggers: topTriggers,
            timeOfDayStats: timeStats,
            weekdayStats: weekdayStats,
            highestRiskTimeOfDay: highestTime,
            highestRiskWeekday: highestWeekday,
            averageMood: avgMood,
            averageCraving: avgCraving,
            averageSleepHours: avgSleep,
            totalRiskEvents: riskEvents.count,
            totalCheckIns: checkIns.count
        )
    }
}
