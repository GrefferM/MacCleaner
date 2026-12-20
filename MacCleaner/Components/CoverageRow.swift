import SwiftUI

struct CoverageRow: View {
    let item: CoverageItem

    private static let iconWidth: CGFloat = 16
    private static let gap: CGFloat = 10
    private static let height: CGFloat = 34

    private var isTodo: Bool { item.status == .todo }

    var body: some View {
        HStack(spacing: Self.gap) {
            Image(systemName: item.status.symbol)
                .foregroundStyle(item.status.tint)
                .frame(width: Self.iconWidth)
                .accessibilityHidden(true)

            Text(item.category.title)
                .foregroundStyle(isTodo ? .textTertiary : .textPrimary)

            Spacer(minLength: Self.gap)

            Text(item.detail)
                .font(.callout)
                .monospacedDigit()
                .foregroundStyle(isTodo ? .textTertiary : .textSecondary)
                .lineLimit(1)
        }
        .frame(minHeight: Self.height)
        .accessibilityElement(children: .combine)
    }
}
