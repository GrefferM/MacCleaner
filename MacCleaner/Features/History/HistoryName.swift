import Cleanup
import SwiftUI

struct HistoryName: View {
    let row: HistoryRow
    let state: HistoryState?
    let conflict: CleanupObstacle?

    private static let entryInset: CGFloat = 22
    private static let gap: CGFloat = 2

    var body: some View {
        switch row.content {
        case let .operation(operation):
            HStack(spacing: Spacing.small) {
                Text(verbatim: operation.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.headline)
                    .tone(.textPrimary)

                Text(operation.entries.count, format: .number)
                    .tone(.textTertiary)
            }
            .padding(.vertical, Spacing.small)
        case let .entry(entry):
            VStack(alignment: .leading, spacing: Self.gap) {
                Text(verbatim: entry.title)
                    .font(.headline)
                    .tone(state?.isGone == true ? .textTertiary : .textPrimary)
                    .lineLimit(1)

                Text(verbatim: entry.place)
                    .font(.path)
                    .tone(.textTertiary)
                    .truncationMode(entry.command == nil ? .middle : .tail)
                    .lineLimit(1)

                if let conflict {
                    HistoryConflict(entry: entry, obstacle: conflict)
                }
            }
            .padding(.vertical, Spacing.tight)
            .padding(.leading, Self.entryInset)
        }
    }
}
