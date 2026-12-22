import SwiftUI

struct MonitorMetric<Graph: View>: View {
    let title: LocalizedStringResource
    let value: String
    let detail: String
    @ViewBuilder let graph: Graph

    private static var titleFont: Font { .system(size: 13, weight: .semibold) }
    private static var valueFont: Font { .system(size: 32, weight: .light) }
    private static var graphHeight: CGFloat { 40 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(Self.titleFont)
                .foregroundStyle(.widgetPrimary)

            Text(value)
                .font(Self.valueFont)
                .foregroundStyle(.widgetPrimary)

            Text(detail)
                .font(.detail)
                .foregroundStyle(.widgetSecondary)

            graph
                .frame(height: Self.graphHeight, alignment: .bottom)
                .padding(.top, Spacing.tight)
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
