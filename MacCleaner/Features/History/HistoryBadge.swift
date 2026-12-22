import SwiftUI

struct HistoryBadge: View {
    let state: HistoryState

    private static let height: CGFloat = 20
    private static let dash: [CGFloat] = [3, 2]

    var body: some View {
        Text(state.title)
            .font(.badge)
            .foregroundStyle(state.tint)
            .padding(.horizontal, Spacing.small)
            .frame(height: Self.height)
            .background(state.fill, in: .capsule)
            .overlay {
                if state.isGone {
                    Capsule().strokeBorder(.separatorLine, style: StrokeStyle(lineWidth: 1, dash: Self.dash))
                }
            }
            .fixedSize()
            .help(Text(verbatim: state.help))
    }
}
