import Cleanup
import SwiftUI

struct HistoryConflict: View {
    let entry: CleanupEntry
    let obstacle: CleanupObstacle

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.small) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(.safetyRisky)

            VStack(alignment: .leading, spacing: Spacing.tight) {
                Text(obstacle.restoreText(entry.title))
                    .foregroundStyle(.textPrimary)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)

                if let trashed = entry.trashed {
                    RowButton(title: .historyReveal) { FileActions.reveal([trashed]) }
                }
            }
        }
        .font(.callout)
        .padding(Spacing.small)
        .background(.safetyRiskyFill, in: .rect(cornerRadius: Radius.medium))
        .padding(.top, Spacing.tight)
        .environment(\.backgroundProminence, .standard)
    }
}
