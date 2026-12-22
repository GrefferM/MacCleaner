import Cleanup
import SwiftUI

struct HistoryView: View {
    @Environment(HistoryStore.self) private var history
    @Environment(ScanStore.self) private var scans
    @Environment(\.searchQuery) private var query
    @Binding var selection: CleanupEntry.ID?
    let onRestore: ([CleanupEntry]) -> Void

    private var operations: [CleanupOperation] {
        history.operations.compactMap { operation in
            let entries = operation.entries.filter(matches)

            return entries.isEmpty ? nil : CleanupOperation(id: operation.id, entries: entries)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            if !scans.hasFullDiskAccess, !history.entries.isEmpty {
                AccessBanner(
                    isAwaitingRestart: false,
                    onOpenSettings: AccessActions.openPrivacySettings,
                    onRestart: {}
                )
            }

            if let failure = history.failure {
                SettingAlert(text: failure)
            }

            if history.entries.isEmpty {
                ContentUnavailableView {
                    Label(String(localized: .screenHistoryTitle), systemImage: Screen.history.symbol)
                } description: {
                    Text(.historyEmpty)
                }
            } else {
                content
            }
        }
        .task { await history.refresh() }
    }

    @ViewBuilder private var content: some View {
        HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
            MetricView(
                value: history.restorable.reduce(0) { $0 + $1.size }.fileSize,
                caption: .historyMetricSize
            )
            MetricView(value: history.restorable.count.formatted(), caption: .historyMetricRestorable)
            MetricView(value: history.operations.count.formatted(), caption: .historyMetricOperations)
        }

        HistoryTable(
            operations: operations,
            present: history.present,
            conflicts: history.conflicts,
            selection: $selection,
            onRestore: onRestore
        )
        .overlay {
            if !query.isEmpty, operations.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
    }

    private func matches(_ entry: CleanupEntry) -> Bool {
        query.isEmpty || [entry.title, entry.original.displayPath].contains { $0.localizedStandardContains(query) }
    }
}
