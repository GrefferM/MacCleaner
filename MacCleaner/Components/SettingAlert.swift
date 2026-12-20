import SwiftUI

struct SettingAlert: View {
    let text: String

    private static let font = Font.system(size: 12)
    private static let iconFont = Font.system(size: 11, weight: .semibold)
    private static let gap: CGFloat = 6
    private static let vertical: CGFloat = 6

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Self.gap) {
            Image(systemName: "exclamationmark.triangle")
                .font(Self.iconFont)

            Text(text)
                .font(Self.font)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(.safetyRisky)
        .padding(.vertical, Self.vertical)
        .padding(.horizontal, Spacing.small)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.safetyRiskyFill, in: .rect(cornerRadius: Radius.medium))
    }
}
