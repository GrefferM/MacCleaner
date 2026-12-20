import SwiftUI

struct EvidenceList: View {
    let reasons: [String]

    private static let gap: CGFloat = 4
    private static let iconGap: CGFloat = 6
    private static let iconFont = Font.system(size: 10, weight: .semibold)

    var body: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            ForEach(reasons, id: \.self) { reason in
                HStack(alignment: .firstTextBaseline, spacing: Self.iconGap) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(Self.iconFont)
                        .foregroundStyle(.safetyRisky)

                    Text(reason)
                        .foregroundStyle(.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
