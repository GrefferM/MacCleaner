import Core
import SwiftUI

struct SourceChip: View {
    let source: Source

    private static let height: CGFloat = 18
    private static let padding: CGFloat = 6
    private static let gap: CGFloat = 4
    private static let font = Font.system(size: 11)
    private static let iconFont = Font.system(size: 9, weight: .semibold)

    @Environment(\.backgroundProminence) private var prominence

    var body: some View {
        HStack(spacing: Self.gap) {
            Image(systemName: source.symbol)
                .font(Self.iconFont)

            Text(source.title)
                .font(Self.font)
        }
        .tone(.textSecondary)
        .padding(.horizontal, Self.padding)
        .frame(height: Self.height)
        .background(
            prominence == .increased ? AnyShapeStyle(.clear) : AnyShapeStyle(.bgSunken),
            in: .rect(cornerRadius: Radius.small)
        )
        .fixedSize()
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
