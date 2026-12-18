import Charts
import SwiftData
import SwiftUI
import UnboundCore

struct StatsView: View {
    @Query private var profiles: [RecoveryProfile]
    @Query(sort: \RelapseEntry.timestamp, order: .reverse) private var relapses: [RelapseEntry]
    @Query(sort: \UrgeLog.timestamp, order: .reverse) private var urgeLogs: [UrgeLog]
    @Query(sort: \DayEntry.timestamp, order: .forward) private var dayEntries: [DayEntry]

    private let analyticsEngine = RiskAnalyticsEngine()
    private var profile: RecoveryProfile? { profiles.first }
    private var now: Date { Date() }

    private var summary: StreakSummary {
        StreakCalculator().calculate(
            journeyStartDate: profile?.journeyStartDate ?? now,
            relapseDates: relapses.map(\.timestamp),
            now: now,
            calendar: .current
        )
    }

    private var report: RiskAnalyticsReport {
        analyticsEngine.analyze(
            relapses: relapses,
            urgeLogs: urgeLogs,
            dayEntries: dayEntries,
            calendar: .current
        )
    }

    private var patternLogs: [TodayLogInput] {
        let entries = dayEntries.map {
            TodayLogInput(id: $0.id, timestamp: $0.timestamp, isRelapse: false, intensity: $0.intensity, triggers: $0.triggers)
        }
        let relapseEntries = relapses.map {
            TodayLogInput(id: $0.id, timestamp: $0.timestamp, isRelapse: true, intensity: nil, triggers: $0.triggers)
        }
        let urgeEntries = urgeLogs.map {
            TodayLogInput(id: $0.id, timestamp: $0.timestamp, isRelapse: false, intensity: $0.intensityBefore, triggers: $0.triggers)
        }
        return TodayInsightEvaluator.logsInWindow(entries + relapseEntries + urgeEntries, now: now, calendar: .current)
    }

    private var insight: String? {
        TodayInsightEvaluator.evaluate(logs: patternLogs, now: now, calendar: .current)
    }

    private struct TechniqueEffect: Identifiable {
        let name: String
        let uses: Int
        let averageChange: Double
        var id: String { name }
    }

    private var effectiveTechniques: [TechniqueEffect] {
        Dictionary(grouping: urgeLogs, by: \.strategyUsed)
            .compactMap { name, logs in
                guard logs.count >= 2 else { return nil }
                let change = logs.reduce(0.0) { $0 + Double($1.intensityBefore - $1.intensityAfter) }
                    / Double(logs.count)
                return TechniqueEffect(name: name, uses: logs.count, averageChange: change)
            }
            .sorted {
                if $0.averageChange != $1.averageChange {
                    return $0.averageChange > $1.averageChange
                }
                return $0.name < $1.name
            }
    }

    private var treeMarks: [TreeRingMark] {
        TodayStreakMarks.marks(
            journeyStartDate: profile?.journeyStartDate ?? now,
            relapseDates: relapses.map(\.timestamp),
            now: now,
            calendar: .current
        ).map { mark in
            let status: TreeRingStatus
            switch mark.status {
            case .clean: status = .clean
            case .relapse: status = .scar
            case .noData: status = .noData
            case .today: status = .today
            }
            return TreeRingMark(
                id: String(mark.date.timeIntervalSince1970),
                status: status,
                accessibilityLabel: TodayFormatting.markLabel(mark)
            )
        }
    }

    private var hasMinimumPatternSample: Bool {
        patternLogs.count >= TodayInsightEvaluator.minimumSample
    }

    var body: some View {
        NavigationStack {
            List {
                streakSection
                insightSection
                techniquesSection
                dailySummarySection
                ringsSection
                patternSection
                trendSection
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(UnboundTheme.Colors.background)
            .navigationTitle("Statystyki")
        }
    }

    private var streakSection: some View {
        Section("Seria i historia") {
            HStack(spacing: UnboundTheme.Spacing.lg) {
                UnboundMetricCell(
                    title: "Rekord",
                    value: "\(summary.longestStreakDays) \(summary.longestStreakDays == 1 ? "dzień" : "dni")"
                )
                UnboundMetricCell(
                    title: "Łącznie czystych",
                    value: "\(summary.totalCleanDays) \(summary.totalCleanDays == 1 ? "dzień" : "dni")"
                )
            }
            HStack(spacing: UnboundTheme.Spacing.lg) {
                UnboundMetricCell(title: "Potknięcia", value: "\(summary.totalRelapses)")
                UnboundMetricCell(title: "Bieżąca seria", value: "\(summary.currentStreakDays) dni")
            }
            .padding(.top, UnboundTheme.Spacing.md)
        }
    }

    private var insightSection: some View {
        Section("Wnioski") {
            if !hasMinimumPatternSample {
                Text("Wzorce po 5 wpisach. Masz \(patternLogs.count).")
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            } else if let insight {
                Label(insight, systemImage: "lightbulb")
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Na razie bez wyraźnego wzorca.")
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            }

            if hasMinimumPatternSample && !report.topTriggers.isEmpty {
                ForEach(report.topTriggers.prefix(3)) { stat in
                    HStack {
                        Text(stat.trigger)
                        Spacer()
                        Text("\(stat.count)x")
                            .font(UnboundTheme.Typography.caption.monospacedDigit())
                            .foregroundStyle(UnboundTheme.Colors.textSecondary)
                    }
                }
            }
        }
    }

    private var techniquesSection: some View {
        Section("Techniki, które pomagały") {
            if effectiveTechniques.isEmpty {
                Text("Ranking po 2 użyciach tej samej techniki. Masz \(urgeLogs.count) zapisanych epizodów.")
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            } else {
                ForEach(effectiveTechniques) { item in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
                            Text(item.name)
                                .font(UnboundTheme.Typography.subheadline.weight(.medium))
                                .foregroundStyle(UnboundTheme.Colors.textPrimary)
                            Text("\(item.uses) użycia")
                                .font(UnboundTheme.Typography.caption)
                                .foregroundStyle(UnboundTheme.Colors.textSecondary)
                        }
                        Spacer()
                        Text("\(item.averageChange >= 0 ? "−" : "+")\(abs(item.averageChange), specifier: "%.1f") pkt")
                            .font(UnboundTheme.Typography.metricValue)
                            .monospacedDigit()
                            .foregroundStyle(item.averageChange >= 0 ? UnboundTheme.Colors.checkInStart : UnboundTheme.Colors.urgeEnd)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(item.name), \(item.uses) użycia, średnia zmiana nasilenia \(item.averageChange, specifier: "%.1f") punktu")
                }
                Text("Zmiana to średnia różnica między nasileniem przed i po zapisie.")
                    .font(UnboundTheme.Typography.caption)
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            }
        }
    }

    private var dailySummarySection: some View {
        Section("Średnie dzienne (\(report.totalLoggedDays) dni · \(report.totalCheckIns) wpisów)") {
            VStack(spacing: UnboundTheme.Spacing.md) {
                HStack(spacing: UnboundTheme.Spacing.md) {
                    UnboundMetricCell(
                        title: "Śr. głód",
                        value: report.averageCraving.map { String(format: "%.1f/10", $0) } ?? "—"
                    )
                    UnboundMetricCell(
                        title: "Śr. szczyt",
                        value: report.averageDailyPeakCraving.map { String(format: "%.1f/10", $0) } ?? "—"
                    )
                }
                HStack(spacing: UnboundTheme.Spacing.md) {
                    UnboundMetricCell(
                        title: "Nastrój",
                        value: report.averageMood.map { String(format: "%.1f/5", $0) } ?? "—"
                    )
                    UnboundMetricCell(
                        title: "Sen",
                        value: report.averageSleepHours.map { String(format: "%.1f h", $0) } ?? "—"
                    )
                }
            }
            .padding(.vertical, UnboundTheme.Spacing.xs)
        }
    }

    private var ringsSection: some View {
        Section("Ostatnie dni") {
            TreeRingTimeline(marks: treeMarks) {
                VStack(spacing: UnboundTheme.Spacing.xs) {
                    Text("\(summary.currentStreakDays)")
                        .font(UnboundTheme.Typography.metricValue)
                        .monospacedDigit()
                        .foregroundStyle(UnboundTheme.Colors.textPrimary)
                    Text("dni")
                        .font(UnboundTheme.Typography.caption)
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                }
            }
            .frame(maxWidth: 240)
            .frame(maxWidth: .infinity)
            .listRowBackground(UnboundTheme.Colors.surface)
        }
    }

    @ViewBuilder
    private var patternSection: some View {
        if hasMinimumPatternSample {
            Section("Pora i dzień tygodnia") {
                if report.highestRiskTimeOfDay == nil && report.highestRiskWeekday == nil {
                    Text("Brak wyraźnego wzorca w zapisach.")
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                } else {
                    LabeledContent("Najczęstsza pora", value: report.highestRiskTimeOfDay?.displayName ?? "—")
                    LabeledContent("Najczęstszy dzień", value: report.highestRiskWeekday?.displayName ?? "—")
                }
            }

            Section("Zapisy według pory") {
                if report.timeOfDayStats.allSatisfy({ $0.riskScore == 0 }) {
                    Text("Brak zdarzeń.")
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                } else {
                    Chart(report.timeOfDayStats) { stat in
                        BarMark(
                            x: .value("Pora", stat.bucket.shortName),
                            y: .value("Zapisy", stat.riskScore)
                        )
                        .foregroundStyle(
                            stat.bucket == report.highestRiskTimeOfDay
                                ? UnboundTheme.Colors.urgeEnd
                                : UnboundTheme.Colors.checkInStart
                        )
                        .cornerRadius(4)
                    }
                    .frame(height: 160)
                    .chartYAxis { AxisMarks(position: .leading) }
                    .padding(.vertical, UnboundTheme.Spacing.xs)
                }
            }

            Section("Zapisy według dnia tygodnia") {
                if report.weekdayStats.allSatisfy({ $0.riskScore == 0 }) {
                    Text("Brak zdarzeń.")
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                } else {
                    Chart(report.weekdayStats) { stat in
                        BarMark(
                            x: .value("Dzień", stat.weekday.shortName),
                            y: .value("Zapisy", stat.riskScore)
                        )
                        .foregroundStyle(
                            stat.weekday == report.highestRiskWeekday
                                ? UnboundTheme.Colors.urgeEnd
                                : UnboundTheme.Colors.checkInStart
                        )
                        .cornerRadius(4)
                    }
                    .frame(height: 160)
                    .chartYAxis { AxisMarks(position: .leading) }
                    .padding(.vertical, UnboundTheme.Spacing.xs)
                }
            }
        }
    }

    private var trendSection: some View {
        Section("Trend dzienny") {
            let recent = Array(report.dailyStats.suffix(14))
            if recent.isEmpty {
                Text("Wykres pojawi się po pierwszym wpisie.")
                    .foregroundStyle(UnboundTheme.Colors.textSecondary)
            } else {
                Chart(recent) { item in
                    LineMark(
                        x: .value("Dzień", item.day, unit: .day),
                        y: .value("Średnia", item.averageIntensity)
                    )
                    .foregroundStyle(UnboundTheme.Colors.checkInStart)
                    .symbol(.circle)

                    if item.entryCount > 1 {
                        PointMark(
                            x: .value("Dzień", item.day, unit: .day),
                            y: .value("Szczyt", item.peakIntensity)
                        )
                        .foregroundStyle(UnboundTheme.Colors.urgeEnd)
                    }
                }
                .frame(height: 160)
                .chartYScale(domain: 0...10)
                .padding(.vertical, UnboundTheme.Spacing.xs)
            }
        }
    }
}
