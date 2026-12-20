import SwiftUI

struct InfoBanner: View {
    let text: LocalizedStringResource

    private static let font = Font.system(size: 12)

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
            Image(systemName: "info.circle")
                .foregroundStyle(.tint)

            Text(text)
                .font(Self.font)
                .tone(.textSecondary)
        }
        .padding(Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bgSunken, in: .rect(cornerRadius: Radius.large))
    }
}
