import SwiftUI

struct StateChip: View {
    let title: String
    let isActive: Bool

    private static let height: CGFloat = 20
    private static let padding: CGFloat = 8
    private static let font = Font.system(size: 11, weight: .semibold)

    var body: some View {
        Text(title)
            .font(Self.font)
            .foregroundStyle(isActive ? .textPrimary : .textTertiary)
            .padding(.horizontal, Self.padding)
            .frame(height: Self.height)
            .background(isActive ? AnyShapeStyle(.bgSunken) : AnyShapeStyle(.clear), in: .capsule)
            .overlay {
                if !isActive {
                    Capsule().strokeBorder(.separatorLine)
                }
            }
            .fixedSize()
    }
}
