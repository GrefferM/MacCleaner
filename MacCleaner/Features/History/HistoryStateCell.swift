import SwiftUI

struct HistoryStateCell: View {
    let state: HistoryState

    private static let gap: CGFloat = 2

    var body: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            HistoryBadge(state: state)

            if let reason = state.reason {
                Text(verbatim: reason)
                    .font(.detail)
                    .tone(.textTertiary)
                    .lineLimit(2)
                    .help(Text(verbatim: reason))
            }
        }
    }
}
