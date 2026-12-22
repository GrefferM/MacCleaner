import Cleanup
import SwiftUI

struct HistoryTable: View {
    let operations: [CleanupOperation]
    let present: Set<CleanupEntry.ID>
    let conflicts: [CleanupEntry.ID: CleanupObstacle]
    @Binding var selection: CleanupEntry.ID?
    let onRestore: ([CleanupEntry]) -> Void

    private var rows: [HistoryRow] {
        operations.flatMap { operation in
            [HistoryRow(id: operation.id, content: .operation(operation))]
                + operation.entries.sorted { $0.size > $1.size }.map { HistoryRow(id: $0.id, content: .entry($0)) }
        }
    }

    var body: some View {
        Table(rows, selection: $selection) {
            TableColumn(Text(.columnName)) { row in
                HistoryName(row: row, state: state(of: row), conflict: conflicts[row.id])
            }
            .width(min: 140, ideal: 160)

            TableColumn(Text(.columnBytes)) { row in
                SizeText(bytes: row.size, isMuted: state(of: row)?.isGone == true)
            }
            .width(84)

            TableColumn(Text(.columnState)) { row in
                stateCell(row)
            }
            .width(112)

            TableColumn(Text(verbatim: "")) { row in
                restoreButton(row)
            }
            .width(100)
        }
        .alternatingRowBackgrounds(.disabled)
    }

    @ViewBuilder private func stateCell(_ row: HistoryRow) -> some View {
        if case let .operation(operation) = row.content {
            let count = restorable(in: operation).count

            let isService = operation.entries.allSatisfy { $0.service != nil }
            let present: LocalizedStringResource = isService
                ? .historyOperationDisabled
                : .historyOperationPresent(count: count)
            let isPermanent = operation.entries.allSatisfy { $0.command != nil }
            let absent: LocalizedStringResource = isPermanent ? .historyOperationPermanent : .historyOperationGone

            if count > 0 || !isService {
                Text(count > 0 ? present : absent)
                    .font(.detail)
                    .tone(.textTertiary)
            }
        } else if let state = state(of: row) {
            HistoryStateCell(state: state)
        }
    }

    @ViewBuilder private func restoreButton(_ row: HistoryRow) -> some View {
        if case let .operation(operation) = row.content {
            let entries = restorable(in: operation)

            if entries.contains(where: { $0.service == nil }) {
                RowButton(title: .historyRestoreAll) { onRestore(entries) }
            }
        } else if let entry = row.entry, present.contains(entry.id) {
            RowButton(title: entry.service == nil ? .historyRestore : .serviceEnable) { onRestore([entry]) }
        }
    }

    private func restorable(in operation: CleanupOperation) -> [CleanupEntry] {
        operation.entries.filter { present.contains($0.id) }
    }

    private func state(of row: HistoryRow) -> HistoryState? {
        row.entry.map { HistoryState($0, isPresent: present.contains($0.id)) }
    }
}
