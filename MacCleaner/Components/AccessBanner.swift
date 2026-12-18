import SwiftUI

struct AccessBanner: View {
    let isAwaitingRestart: Bool
    let onOpenSettings: () -> Void
    let onRestart: () -> Void

    private static let verticalInset: CGFloat = 12
    private static let horizontalInset: CGFloat = 14

    private var message: String {
        isAwaitingRestart
            ? "Після надання доступу застосунок треба перезапустити."
            : "Без нього Диск, Встановлене, Залишки й Фон не побачать частину папок у ~/Library. "
                + "Сканувати можна й так, але результат буде неповним."
    }

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.medium) {
            Image(systemName: "lock")
                .foregroundStyle(.safetyReview)
            VStack(alignment: .leading, spacing: Spacing.tight) {
                Text("Немає повного доступу до диска")
                    .fontWeight(.semibold)
                    .foregroundStyle(.textPrimary)
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.textSecondary)
            }
            Spacer(minLength: Spacing.medium)
            if isAwaitingRestart {
                Button("Перезапустити", action: onRestart)
            } else {
                Button("Відкрити налаштування приватності", action: onOpenSettings)
            }
        }
        .padding(.vertical, Self.verticalInset)
        .padding(.horizontal, Self.horizontalInset)
        .background(.safetyReviewFill, in: .rect(cornerRadius: Radius.large))
    }
}

#Preview("Світла") {
    AccessBanner(isAwaitingRestart: false, onOpenSettings: {}, onRestart: {})
        .padding(Spacing.large)
        .frame(width: 900)
        .preferredColorScheme(.light)
}

#Preview("Темна, чекає перезапуску") {
    AccessBanner(isAwaitingRestart: true, onOpenSettings: {}, onRestart: {})
        .padding(Spacing.large)
        .frame(width: 900)
        .preferredColorScheme(.dark)
}
