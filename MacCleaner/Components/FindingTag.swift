import Core
import SwiftUI

struct FindingTag: View {
    let title: LocalizedStringResource

    private static let height: CGFloat = 16
    private static let padding: CGFloat = 5
    private static let radius: CGFloat = 4
    private static let font = Font.system(size: 10, weight: .semibold)

    @Environment(\.backgroundProminence) private var prominence

    var body: some View {
        Text(title)
            .font(Self.font)
            .tone(.textSecondary)
            .padding(.horizontal, Self.padding)
            .frame(height: Self.height)
            .overlay {
                RoundedRectangle(cornerRadius: Self.radius)
                    .strokeBorder(prominence == .increased ? AnyShapeStyle(.primary) : AnyShapeStyle(.separatorLine))
            }
            .fixedSize()
    }
}
