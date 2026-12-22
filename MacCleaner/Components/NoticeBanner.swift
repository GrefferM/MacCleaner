import SwiftUI

struct NoticeBanner: View {
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
    var tint = Color.safetyReview
    var fill = Color.safetyReviewFill

    private static let verticalInset: CGFloat = 10
    private static let gap: CGFloat = 2

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(tint)

            VStack(alignment: .leading, spacing: Self.gap) {
                Text(title)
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
        .background(fill, in: .rect(cornerRadius: Radius.large))
    }
}

#Preview("Light") {
    NoticeBanner(title: .cleanupPermanentTitle, detail: .cleanupPermanentDetail)
        .padding(Spacing.large)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    NoticeBanner(title: .cleanupPermanentTitle, detail: .cleanupPermanentDetail)
        .padding(Spacing.large)
        .preferredColorScheme(.dark)
}
