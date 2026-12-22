import Cleanup
import Core
import SwiftUI

struct ShellInspector: View {
    let finding: Finding?
    let entry: CleanupEntry.ID?
    let showsHistory: Bool
    let onRestore: ([CleanupEntry]) -> Void

    @Environment(HistoryStore.self) private var history

    var body: some View {
        InspectorPane {
            if showsHistory, let entry = history.entries.first(where: { $0.id == entry }) {
                HistoryInspector(
                    entry: entry,
                    operationCount: history.entries.count { $0.operation == entry.operation },
                    isPresent: history.present.contains(entry.id),
                    onRestore: { onRestore([entry]) }
                )
            } else if !showsHistory, let finding {
                FindingInspector(
                    finding: finding,
                    symbol: Screen(finding.scanner).symbol,
                    onReveal: { FileActions.reveal(finding.paths) },
                    onCopy: { FileActions.copy(finding.paths) }
                )
                .id(finding.id)
            } else {
                InspectorPlaceholder()
            }
        }
    }
}
