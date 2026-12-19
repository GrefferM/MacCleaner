import SwiftUI

struct AccessBanner: View {
    let isAwaitingRestart: Bool
    let onOpenSettings: () -> Void
    let onRestart: () -> Void

    private static let verticalInset: CGFloat = 12
    private static let horizontalInset: CGFloat = 14

    private var message: LocalizedStringResource {
        isAwaitingRestart ? .accessRestartMessage : .accessMessage
    }

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.medium) {
            Image(systemName: "lock")
                .foregroundStyle(.safetyReview)

            VStack(alignment: .leading, spacing: Spacing.tight) {
                Text(.accessTitle)
                    .fontWeight(.semibold)
                    .foregroundStyle(.textPrimary)

                Text(message)
                    .font(.callout)
                    .foregroundStyle(.textSecondary)
            }

            Spacer(minLength: Spacing.medium)

            if isAwaitingRestart {
                Button(String(localized: .actionRestart), action: onRestart)
            } else {
                Button(String(localized: .actionSettings), action: onOpenSettings)
            }
        }
        .padding(.vertical, Self.verticalInset)
        .padding(.horizontal, Self.horizontalInset)
        .background(.safetyReviewFill, in: .rect(cornerRadius: Radius.large))
    }
}

#Preview("Light") {
    AccessBanner(isAwaitingRestart: false, onOpenSettings: {}, onRestart: {})
        .padding(Spacing.large)
        .frame(width: 900)
        .preferredColorScheme(.light)
}

#Preview("Dark, awaiting restart") {
    AccessBanner(isAwaitingRestart: true, onOpenSettings: {}, onRestart: {})
        .padding(Spacing.large)
        .frame(width: 900)
        .preferredColorScheme(.dark)
}
