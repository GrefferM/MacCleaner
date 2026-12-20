import SwiftUI

struct ScanCoverage: View {
    let items: [CoverageItem]

    private static let horizontalPadding: CGFloat = 14
    private static let verticalPadding: CGFloat = 6

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(.coverageTitle)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.textPrimary)

            VStack(spacing: 0) {
                ForEach(items) { item in
                    CoverageRow(item: item)

                    if item.id != items.last?.id {
                        Divider()
                    }
                }
            }
            .padding(.horizontal, Self.horizontalPadding)
            .padding(.vertical, Self.verticalPadding)
            .card()
        }
    }
}
