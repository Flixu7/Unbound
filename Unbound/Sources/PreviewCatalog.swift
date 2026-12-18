import SwiftData
import SwiftUI
import UnboundCore

#Preview("Dziś — puste dane") {
    DashboardView()
        .modelContainer(
            for: [
                RecoveryProfile.self,
                RelapseEntry.self,
                DayEntry.self,
                UrgeLog.self,
                IfThenPlan.self,
                PersonalReason.self
            ],
            inMemory: true
        )
}

#Preview("Dziś — duży tekst") {
    DashboardView()
        .modelContainer(
            for: [
                RecoveryProfile.self,
                RelapseEntry.self,
                DayEntry.self,
                UrgeLog.self,
                IfThenPlan.self,
                PersonalReason.self
            ],
            inMemory: true
        )
        .dynamicTypeSize(.accessibility3)
}

#Preview("Mam głód — puste dane") {
    CravingSOSView()
        .modelContainer(
            for: [
                RecoveryProfile.self,
                IfThenPlan.self,
                DayEntry.self,
                RelapseEntry.self,
                UrgeLog.self,
                PersonalReason.self,
                ReplacementActivity.self
            ],
            inMemory: true
        )
}

#Preview("Statystyki — puste dane") {
    StatsView()
        .modelContainer(
            for: [RecoveryProfile.self, RelapseEntry.self, UrgeLog.self, DayEntry.self],
            inMemory: true
        )
}
