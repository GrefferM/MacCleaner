import SwiftUI

struct RunningBanner: View {
    let names: [String]
    let detail: LocalizedStringResource

    private static let verticalInset: CGFloat = 10
    private static let gap: CGFloat = 2

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(.safetyReview)

            VStack(alignment: .leading, spacing: Self.gap) {
                Text(.cleanupRunningTitle(apps: names.joined(separator: ", ")))
                    .fontWeight(.semibold)
                    .foregroundStyle(.textPrimary)

                Text(detail)
                    .foregroundStyle(.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .font(.callout)
        .padding(.vertical, Self.verticalInset)
        .padding(.horizontal, Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.safetyReviewFill, in: .rect(cornerRadius: Radius.large))
    }
}
