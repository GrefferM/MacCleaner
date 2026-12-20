import SwiftUI

struct MetricView: View {
    let value: String
    let caption: LocalizedStringResource
    var isHero = false

    private static let gap: CGFloat = 2

    var body: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            Text(value)
                .font(isHero ? .metricHero : .metric)
                .monospacedDigit()
                .foregroundStyle(.textPrimary)
                .lineLimit(1)
                .numericChange(value)

            Text(caption)
                .font(.callout)
                .foregroundStyle(.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    MetricPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    MetricPreview()
        .preferredColorScheme(.dark)
}

private struct MetricPreview: View {
    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
            MetricView(value: Int64(42_600_000_000).fileSize, caption: .resultReclaimable, isHero: true)
            MetricView(value: Int64(21_300_000_000).fileSize, caption: .resultSafe)
        }
        .padding(Spacing.large)
    }
}
