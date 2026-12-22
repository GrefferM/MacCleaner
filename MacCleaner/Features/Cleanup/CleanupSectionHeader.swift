import Core
import SwiftUI

struct CleanupSectionHeader: View {
    let section: CleanupSection
    let isExpanded: Bool

    private static let inset: CGFloat = 20
    private static let height: CGFloat = 34

    var body: some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: "chevron.right")
                .font(.detail.weight(.semibold))
                .foregroundStyle(.textTertiary)
                .rotationEffect(.degrees(isExpanded ? 90 : 0))
                .frame(width: Spacing.regular)

            if case let .level(level) = section.kind {
                Image(systemName: level.symbol)
                    .foregroundStyle(level.tint)
            }

            Text(section.title)
                .fontWeight(.semibold)

            Text(verbatim: section.count ?? section.rows.count.formatted())
                .foregroundStyle(.textTertiary)

            Spacer()

            if let size = section.size {
                Text(verbatim: size.fileSize)
                    .fontWeight(.semibold)
            }
        }
        .font(.callout)
        .monospacedDigit()
        .foregroundStyle(.textPrimary)
        .padding(.horizontal, Self.inset)
        .frame(height: Self.height)
        .background(.bgSunken)
        .contentShape(.rect)
    }
}
