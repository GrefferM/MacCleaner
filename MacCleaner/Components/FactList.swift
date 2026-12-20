import Core
import SwiftUI

struct FactList: View {
    let facts: [Fact]

    private static let rowGap: CGFloat = 3
    private static let wideGap: CGFloat = 2

    var body: some View {
        VStack(alignment: .leading, spacing: Self.rowGap) {
            ForEach(facts, id: \.label) { fact in
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.medium) {
                        Text(fact.label)
                            .foregroundStyle(.textSecondary)

                        Spacer(minLength: 0)

                        Text(fact.value)
                            .foregroundStyle(.textPrimary)
                            .monospacedDigit()
                    }

                    VStack(alignment: .leading, spacing: Self.wideGap) {
                        Text(fact.label)
                            .foregroundStyle(.textSecondary)

                        Text(fact.value)
                            .foregroundStyle(.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}
