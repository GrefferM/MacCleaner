import SwiftUI

struct EmptyState: View {
    let symbol: String
    let title: LocalizedStringResource
    let message: Text
    let actionTitle: LocalizedStringResource
    var actionSymbol: String?
    var note: LocalizedStringResource?
    var fillsHeight = true
    let action: () -> Void

    private static let symbolSize: CGFloat = 28
    private static let messageWidth: CGFloat = 360
    private static let compactVerticalInset: CGFloat = 40

    var body: some View {
        VStack(spacing: Spacing.medium) {
            Image(systemName: symbol)
                .font(.system(size: Self.symbolSize))
                .foregroundStyle(.textTertiary)

            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.textPrimary)

            message
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: Self.messageWidth)

            Button(action: action) {
                if let actionSymbol {
                    Label {
                        Text(actionTitle)
                    } icon: {
                        Image(systemName: actionSymbol)
                    }
                } else {
                    Text(actionTitle)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(fillsHeight ? .regular : .large)
            .padding(.top, Spacing.tight)

            if let note {
                Text(note)
                    .font(.callout)
                    .foregroundStyle(.textTertiary)
            }
        }
        .padding(.horizontal, Spacing.extraLarge)
        .padding(.vertical, fillsHeight ? Spacing.extraLarge : Self.compactVerticalInset)
        .frame(maxWidth: .infinity, maxHeight: fillsHeight ? .infinity : nil)
        .background(.bgSunken, in: .rect(cornerRadius: Radius.large))
    }
}

#Preview("Light") {
    EmptyState(
        symbol: "internaldrive",
        title: .stateNotScanned,
        message: Text(.screenDiskSummary),
        actionTitle: .actionScan,
        action: {}
    )
    .padding(Spacing.large)
    .frame(width: 600, height: 400)
    .preferredColorScheme(.light)
}

#Preview("Dark, compact") {
    EmptyState(
        symbol: "arrow.clockwise",
        title: .overviewFirstTitle,
        message: Text(.overviewFirstMessage),
        actionTitle: .actionScanAll,
        actionSymbol: "arrow.clockwise",
        note: .overviewFirstNote,
        fillsHeight: false,
        action: {}
    )
    .padding(Spacing.large)
    .frame(width: 600)
    .preferredColorScheme(.dark)
}
