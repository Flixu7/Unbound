import SwiftUI
import UnboundCore

struct TodayPlanBlock: View {
    let plan: TodayPlanInput

    var body: some View {
        VStack(alignment: .leading, spacing: UnboundTheme.Spacing.xs) {
            Text("Jeśli \(plan.triggerCondition)")
                .font(UnboundTheme.Typography.subheadline)
                .foregroundStyle(UnboundTheme.Colors.textSecondary)
            Text(plan.actionPlan)
                .font(UnboundTheme.Typography.body)
                .foregroundStyle(UnboundTheme.Colors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
