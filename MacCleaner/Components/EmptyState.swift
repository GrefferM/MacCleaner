import SwiftUI

struct EmptyState: View {
    let symbol: String
    let title: String
    let message: String
    let actionTitle: String
    let action: () -> Void

    private static let symbolSize: CGFloat = 28
    private static let messageWidth: CGFloat = 360

    var body: some View {
        VStack(spacing: Spacing.medium) {
            Image(systemName: symbol)
                .font(.system(size: Self.symbolSize))
                .foregroundStyle(.textTertiary)
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.textPrimary)
            Text(message)
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: Self.messageWidth)
            Button(actionTitle, action: action)
                .buttonStyle(.borderedProminent)
                .padding(.top, Spacing.tight)
        }
        .padding(Spacing.extraLarge)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.bgSunken, in: .rect(cornerRadius: Radius.large))
    }
}

#Preview("Світла") {
    EmptyState(
        symbol: "internaldrive",
        title: "Ще не сканувалось",
        message: "Куди пішло місце: кеші, Docker, node_modules, IDE, моделі, Xcode.",
        actionTitle: "Сканувати",
        action: {}
    )
    .padding(Spacing.large)
    .frame(width: 600, height: 400)
    .preferredColorScheme(.light)
}

#Preview("Темна") {
    EmptyState(
        symbol: "internaldrive",
        title: "Ще не сканувалось",
        message: "Куди пішло місце: кеші, Docker, node_modules, IDE, моделі, Xcode.",
        actionTitle: "Сканувати",
        action: {}
    )
    .padding(Spacing.large)
    .frame(width: 600, height: 400)
    .preferredColorScheme(.dark)
}
