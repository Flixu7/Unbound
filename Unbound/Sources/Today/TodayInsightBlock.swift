import SwiftUI

struct TodayInsightBlock: View {
    let text: String

    var body: some View {
        Text(text)
            .font(UnboundTheme.Typography.body)
            .foregroundStyle(UnboundTheme.Colors.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel(text)
    }
}
