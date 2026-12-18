import Combine
import SwiftData
import SwiftUI
import UIKit
import UnboundCore

struct CravingSOSView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @Query private var profiles: [RecoveryProfile]
    @Query(sort: \IfThenPlan.createdAt, order: .reverse) private var plans: [IfThenPlan]
    @Query(sort: \DayEntry.timestamp, order: .reverse) private var dayEntries: [DayEntry]
    @Query(sort: \RelapseEntry.timestamp, order: .reverse) private var relapses: [RelapseEntry]
    @Query(sort: \UrgeLog.timestamp, order: .reverse) private var urgeLogs: [UrgeLog]
    @Query(sort: \PersonalReason.createdAt, order: .reverse) private var reasons: [PersonalReason]
    @Query(sort: \ReplacementActivity.timesUsed, order: .reverse) private var activities: [ReplacementActivity]

    private let totalSeconds = 600
    @State private var remainingSeconds = 600
    @State private var isTimerRunning = false
    @State private var timerTargetDate: Date?
    @State private var timerTicker = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()
    @State private var breathingMode: BreathingPattern = .calming446
    @State private var isBreathingActive = false
    @State private var breathingPhaseLabel = "Gotowy"
    @State private var breathingScale: CGFloat = 0.65
    @State private var breathingTask: Task<Void, Never>?
    @State private var intensityBefore = 7
    @State private var intensityAfter = 3
    @State private var selectedTriggers: Set<String> = []
    @State private var highlightedActivity: ReplacementActivity?
    @State private var showSaveConfirmation = false
    @State private var showEntrySheet = false

    private enum BreathingPattern: String, CaseIterable, Identifiable {
        case calming446 = "4–4–6"
        case box4444 = "4–4–4–4"

        var id: String { rawValue }
    }

    private var profile: RecoveryProfile? { profiles.first }
    private var progress: Double {
        Double(totalSeconds - remainingSeconds) / Double(totalSeconds)
    }

    private var waveMessage: String {
        if remainingSeconds == 0 { return "Fala opadła. Co pomoże Ci teraz?" }
        switch progress {
        case ..<0.3: return "Impuls może jeszcze narastać."
        case ..<0.7: return "Zauważ go. Nie musisz za nim iść."
        default: return "Fala zaczyna opadać."
        }
    }

    private var selectedPlan: IfThenPlan? {
        let active = plans.filter(\.isActive)
        let inputs = active.map {
            TodayPlanInput(
                triggerCondition: $0.triggerCondition,
                actionPlan: $0.actionPlan,
                isActive: true
            )
        }
        let logs = dayEntries.map {
            TodayLogInput(id: $0.id, timestamp: $0.timestamp, isRelapse: false, intensity: $0.intensity, triggers: $0.triggers)
        } + relapses.map {
            TodayLogInput(id: $0.id, timestamp: $0.timestamp, isRelapse: true, intensity: nil, triggers: $0.triggers)
        } + urgeLogs.map {
            TodayLogInput(id: $0.id, timestamp: $0.timestamp, isRelapse: false, intensity: $0.intensityBefore, triggers: $0.triggers)
        }
        let hour = Calendar.current.component(.hour, from: Date())
        guard let choice = TodayPlanSelector.select(
            plans: inputs,
            lastTriggers: TodayPlanSelector.lastTriggers(from: logs, now: Date()),
            hour: hour
        ) else {
            return nil
        }
        return active.first {
            $0.triggerCondition == choice.triggerCondition && $0.actionPlan == choice.actionPlan
        }
    }

    private var contactMessage: String {
        let name = profile?.accountabilityContactName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let greeting = name.isEmpty ? "Cześć!" : "Cześć \(name)!"
        return "\(greeting) Mam trudniejszy moment. Możesz chwilę porozmawiać albo napisać?"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                UnboundTheme.Colors.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xl) {
                        waveSection
                        planSection
                        contactSection
                        toolsSection
                        journalSection
                    }
                    .padding(.horizontal, UnboundTheme.Spacing.lg)
                    .padding(.top, UnboundTheme.Spacing.lg)
                    .padding(.bottom, UnboundTheme.Spacing.xl)
                    .frame(maxWidth: 620)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Mam głód")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button {
                    close()
                } label: {
                    Text("Zamknij")
                        .font(UnboundTheme.Typography.subheadline.weight(.semibold))
                        .foregroundStyle(UnboundTheme.Colors.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(
                            RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous)
                                .fill(UnboundTheme.Colors.surface)
                        )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, UnboundTheme.Spacing.lg)
                .padding(.top, UnboundTheme.Spacing.sm)
                .padding(.bottom, UnboundTheme.Spacing.sm)
                .background(UnboundTheme.Colors.background.opacity(0.96))
            }
            .onReceive(timerTicker) { _ in
                updateTimer()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active {
                    isTimerRunning = false
                    stopBreathing()
                } else if let timerTargetDate {
                    isTimerRunning = true
                    remainingSeconds = max(0, Int(ceil(timerTargetDate.timeIntervalSinceNow)))
                }
            }
            .onDisappear {
                stopBreathing()
            }
            .sheet(isPresented: $showEntrySheet) {
                DayEntrySheetView()
            }
            .alert("Zapisano", isPresented: $showSaveConfirmation) {
                Button("OK") { close() }
            } message: {
                Text("Epizod zapisany na tym urządzeniu.")
            }
        }
    }

    private var waveSection: some View {
        VStack(spacing: UnboundTheme.Spacing.lg) {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(UnboundTheme.Colors.surface)

                if isTimerRunning && !reduceMotion && scenePhase == .active {
                    WaveShape(phase: 0, progress: progress)
                        .fill(UnboundTheme.Colors.urgeStart)
                        .phaseAnimator([CGFloat.zero, .pi, 2 * .pi]) { _, phase in
                            WaveShape(phase: phase, progress: progress)
                                .fill(
                                    LinearGradient(
                                        colors: [UnboundTheme.Colors.urgeStart, UnboundTheme.Colors.urgeEnd],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .accessibilityHidden(true)
                        } animation: { _ in
                            .easeInOut(duration: 1.8)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                } else {
                    WaveShape(phase: 0.5, progress: progress)
                        .fill(
                            LinearGradient(
                                colors: [UnboundTheme.Colors.urgeStart.opacity(0.78), UnboundTheme.Colors.urgeEnd.opacity(0.78)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                }

                VStack(spacing: UnboundTheme.Spacing.sm) {
                    Image(systemName: "water.waves")
                        .font(.system(size: 28, weight: .medium))
                        .accessibilityHidden(true)
                    Text(waveMessage)
                        .font(.system(.title3, design: .serif).weight(.medium))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(isTimerRunning ? "Zostań z falą" : (remainingSeconds == 0 ? "Możesz zakończyć albo zacząć ponownie." : "Dziesięć minut dla siebie, bez odliczania."))
                        .font(UnboundTheme.Typography.subheadline)
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(.white)
                .padding(UnboundTheme.Spacing.xl)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 250)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Fala głodu. \(waveMessage)")
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 250)
            .accessibilityValue(waveMessage)

            HStack(spacing: UnboundTheme.Spacing.md) {
                Button {
                    toggleTimer()
                } label: {
                    Label(
                        isTimerRunning ? "Pauza" : (progress > 0 && remainingSeconds > 0 ? "Wznów" : "Rozpocznij"),
                        systemImage: isTimerRunning ? "pause.fill" : "play.fill"
                    )
                }
                .buttonStyle(UnboundPrimaryButtonStyle(tint: UnboundTheme.Colors.urgeEnd))

                Button {
                    resetTimer()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .frame(width: 52, height: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(UnboundSecondaryButtonStyle(foreground: UnboundTheme.Colors.textPrimary))
                .accessibilityLabel("Zacznij falę od nowa")
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var planSection: some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.md) {
            sectionTitle("Jeden krok")
            if let plan = selectedPlan {
                VStack(alignment: .leading, spacing: UnboundTheme.Spacing.md) {
                    Text("Jeśli \(plan.triggerCondition),")
                        .font(UnboundTheme.Typography.subheadline)
                        .foregroundStyle(UnboundTheme.Colors.textSecondary)
                    Text(plan.actionPlan)
                        .font(UnboundTheme.Typography.body)
                        .foregroundStyle(UnboundTheme.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Zastosowałem ten plan") {
                        plan.timesUsed += 1
                        try? modelContext.save()
                    }
                    .font(UnboundTheme.Typography.subheadline.weight(.medium))
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)
                    .frame(minHeight: 44, alignment: .leading)
                }
                .padding(UnboundTheme.Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(UnboundTheme.Colors.surface, in: RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous))
            } else {
                Text("Odłóż telefon poza zasięg i przejdź na chwilę do innego pomieszczenia.")
                    .font(UnboundTheme.Typography.body)
                    .foregroundStyle(UnboundTheme.Colors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var contactSection: some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.sm) {
            sectionTitle("Kontakt")
            ShareLink(item: contactMessage) {
                Label(
                    profile?.accountabilityContactName.isEmpty == false
                        ? "Napisz do \(profile?.accountabilityContactName ?? "")"
                        : "Napisz do bliskiej osoby",
                    systemImage: "message"
                )
                .font(UnboundTheme.Typography.subheadline.weight(.medium))
                .foregroundStyle(UnboundTheme.Colors.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(UnboundTheme.Colors.surface, in: RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous))
            }
            Text("Wiadomość wyślesz ręcznie przez menu udostępniania.")
                .font(UnboundTheme.Typography.caption)
                .foregroundStyle(UnboundTheme.Colors.textSecondary)
        }
    }

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.md) {
            sectionTitle("Dodatkowe narzędzia")
            DisclosureGroup("Oddech i czynności") {
                VStack(alignment: .leading, spacing: UnboundTheme.Spacing.lg) {
                    Picker("Rytm oddechu", selection: $breathingMode) {
                        ForEach(BreathingPattern.allCases) { pattern in
                            Text(pattern.rawValue).tag(pattern)
                        }
                    }
                    .pickerStyle(.segmented)
                    .disabled(isBreathingActive)

                    HStack {
                        Circle()
                            .fill(UnboundTheme.Colors.checkInStart.opacity(0.22))
                            .frame(width: 42, height: 42)
                            .scaleEffect(breathingScale)
                            .accessibilityHidden(true)
                        Text(breathingPhaseLabel)
                            .font(UnboundTheme.Typography.subheadline)
                            .foregroundStyle(UnboundTheme.Colors.textPrimary)
                        Spacer()
                        Button(isBreathingActive ? "Stop" : "Start") {
                            isBreathingActive ? stopBreathing() : startBreathing()
                        }
                        .frame(minWidth: 44, minHeight: 44)
                    }

                    if let reason = reasons.first(where: \.isPinned) ?? reasons.first {
                        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
                            Text("Mój powód")
                                .font(UnboundTheme.Typography.caption)
                                .foregroundStyle(UnboundTheme.Colors.textSecondary)
                            Text(reason.text)
                                .font(UnboundTheme.Typography.body)
                                .foregroundStyle(UnboundTheme.Colors.textPrimary)
                        }
                    }

                    if let picked = highlightedActivity ?? activities.first {
                        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
                            Text("Zrób zamiast tego")
                                .font(UnboundTheme.Typography.caption)
                                .foregroundStyle(UnboundTheme.Colors.textSecondary)
                            Text(picked.title)
                                .font(UnboundTheme.Typography.body)
                                .foregroundStyle(UnboundTheme.Colors.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                            Button("Wybierz inną czynność") {
                                highlightedActivity = activities
                                    .filter { $0.id != picked.id }
                                    .randomElement() ?? picked
                            }
                            .frame(minHeight: 44, alignment: .leading)
                        }
                    }
                }
                .padding(.vertical, UnboundTheme.Spacing.md)
            }
            .font(UnboundTheme.Typography.subheadline.weight(.medium))
            .tint(UnboundTheme.Colors.textPrimary)
            .padding(UnboundTheme.Spacing.lg)
            .background(UnboundTheme.Colors.surface, in: RoundedRectangle(cornerRadius: UnboundTheme.Radius.medium, style: .continuous))
        }
    }

    private var journalSection: some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.md) {
            sectionTitle("Po fali")
            Stepper("Nasilenie przed: \(intensityBefore)/10", value: $intensityBefore, in: 1...10)
            Stepper("Nasilenie teraz: \(intensityAfter)/10", value: $intensityAfter, in: 0...10)
            FlowLayout(spacing: UnboundTheme.Spacing.sm) {
                ForEach(CBTContentLibrary.defaultTriggers, id: \.self) { trigger in
                    TagChip(title: trigger, isSelected: selectedTriggers.contains(trigger)) {
                        if selectedTriggers.contains(trigger) {
                            selectedTriggers.remove(trigger)
                        } else {
                            selectedTriggers.insert(trigger)
                        }
                    }
                }
            }
            Button("Zapisz epizod i wyjdź") {
                saveEpisode()
            }
            .buttonStyle(UnboundSecondaryButtonStyle())
            Button("Dodaj wpis dziennika") {
                showEntrySheet = true
            }
            .font(UnboundTheme.Typography.subheadline)
            .foregroundStyle(UnboundTheme.Colors.textSecondary)
            .frame(minHeight: 44)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(UnboundTheme.Typography.sectionTitle)
            .foregroundStyle(UnboundTheme.Colors.textPrimary)
    }

    private func toggleTimer() {
        guard scenePhase == .active else { return }
        if isTimerRunning {
            isTimerRunning = false
            timerTargetDate = nil
            return
        }
        if remainingSeconds == 0 {
            remainingSeconds = totalSeconds
        }
        timerTargetDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        isTimerRunning = true
    }

    private func resetTimer() {
        timerTargetDate = nil
        isTimerRunning = false
        remainingSeconds = totalSeconds
    }

    private func updateTimer() {
        guard isTimerRunning, let timerTargetDate else { return }
        remainingSeconds = max(0, Int(ceil(timerTargetDate.timeIntervalSinceNow)))
        if remainingSeconds == 0 {
            isTimerRunning = false
            self.timerTargetDate = nil
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    private func startBreathing() {
        stopBreathing()
        isBreathingActive = true
        let pattern = breathingMode
        breathingTask = Task { @MainActor in
            while !Task.isCancelled && isBreathingActive && scenePhase == .active {
                breathingPhaseLabel = "Wdech"
                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 4)) {
                    breathingScale = 1
                }
                try? await Task.sleep(for: .seconds(4))
                if Task.isCancelled || !isBreathingActive { break }

                breathingPhaseLabel = "Pauza"
                try? await Task.sleep(for: .seconds(4))
                if Task.isCancelled || !isBreathingActive { break }

                let exhaleDuration: Double = pattern == .calming446 ? 6 : 4
                breathingPhaseLabel = "Wydech"
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(reduceMotion ? nil : .easeInOut(duration: exhaleDuration)) {
                    breathingScale = 0.62
                }
                try? await Task.sleep(for: .seconds(exhaleDuration))
                if Task.isCancelled || !isBreathingActive { break }

                if pattern == .box4444 {
                    breathingPhaseLabel = "Pauza"
                    try? await Task.sleep(for: .seconds(4))
                }
            }
        }
    }

    private func stopBreathing() {
        isBreathingActive = false
        breathingTask?.cancel()
        breathingTask = nil
        breathingPhaseLabel = "Gotowy"
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) {
            breathingScale = 0.65
        }
    }

    private func saveEpisode() {
        let log = UrgeLog(
            timestamp: Date(),
            durationSeconds: totalSeconds - remainingSeconds,
            completedTimer: remainingSeconds == 0,
            intensityBefore: intensityBefore,
            intensityAfter: intensityAfter,
            triggers: Array(selectedTriggers).sorted(),
            strategyUsed: "Urge surfing"
        )
        modelContext.insert(log)
        try? modelContext.save()
        showSaveConfirmation = true
    }

    private func close() {
        stopBreathing()
        isTimerRunning = false
        dismiss()
    }
}

private struct WaveShape: Shape {
    var phase: CGFloat
    var progress: Double

    var animatableData: AnimatablePair<CGFloat, Double> {
        get { AnimatablePair(phase, progress) }
        set {
            phase = newValue.first
            progress = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let clampedProgress = min(max(progress, 0), 1)
        let baseline = rect.maxY - rect.height * CGFloat(0.18 + clampedProgress * 0.5)
        let amplitude = min(rect.height * 0.08, rect.width * 0.035)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: baseline))
        for x in stride(from: rect.minX, through: rect.maxX, by: 2) {
            let relativeX = (x - rect.minX) / max(rect.width, 1)
            let y = baseline + sin(relativeX * .pi * 2 + phase) * amplitude
            path.addLine(to: CGPoint(x: x, y: y))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
