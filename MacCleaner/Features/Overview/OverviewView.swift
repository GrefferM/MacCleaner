import Core
import SwiftUI

struct OverviewView: View {
    @Environment(ScanStore.self) private var store
    @State private var isAwaitingRestart = false
    @Environment(\.searchQuery) private var search
    let onScan: () -> Void
    let onOpen: (Screen) -> Void
    let onFocus: (Finding) -> Void

    private var groups: [FindingGroup] {
        let disk = FindingGroup.byCategory(store.findings(for: .disk))

        let others = ScannerID.allCases.filter { $0 != .disk }.compactMap { id -> FindingGroup? in
            let findings = store.findings(for: id)

            guard !findings.isEmpty else { return nil }

            return FindingGroup(
                id: "group.\(id)",
                title: String(localized: Screen(id).title),
                color: .textSecondary,
                symbol: Screen(id).symbol,
                findings: findings
            )
        }

        return (disk + others).compactMap { $0.searched(search) }.filter { $0.size > 0 }.byReclaimable
    }

    private var diskSegments: [DiskBar.Segment] { DiskBar.segments(for: store.findings(for: .disk)) }

    private var coverage: [CoverageItem]? {
        let state = store.state(for: .disk)

        guard state.isDone else { return nil }

        let failure: String? = if case let .failed(reason) = state { reason } else { nil }
        let items = CoverageItem.items(states: store.coverage, findings: store.findings(for: .disk), failure: failure)

        return items.allSatisfy { $0.status == .done } ? nil : items
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                if !store.hasFullDiskAccess {
                    AccessBanner(
                        isAwaitingRestart: isAwaitingRestart,
                        onOpenSettings: openPrivacySettings,
                        onRestart: relaunch
                    )
                }

                if store.hasScanned {
                    VStack(alignment: .leading, spacing: Spacing.large) {
                        OverviewMetrics()

                        if let volume = store.volume {
                            DiskBar(
                                segments: diskSegments,
                                volume: volume,
                                decomposed: store.decomposedCount,
                                onSelect: openCategory
                            )
                        }
                    }
                } else {
                    EmptyState(
                        symbol: "arrow.clockwise",
                        title: .overviewFirstTitle,
                        message: Text(.overviewFirstMessage),
                        actionTitle: .actionScanAll,
                        actionSymbol: "arrow.clockwise",
                        note: .overviewFirstNote,
                        fillsHeight: false,
                        action: onScan
                    )
                    .disabled(!store.canScan(ScannerID.allCases))
                }

                ScannerTiles(onOpen: onOpen)

                if store.hasScanned {
                    if !search.isEmpty, groups.isEmpty {
                        ContentUnavailableView.search(text: search)
                    } else {
                        TopFindingsView(
                            groups: groups,
                            isLive: store.isScanning,
                            onOpen: onOpen,
                            onFocus: onFocus,
                            expanded: search.isEmpty ? [] : Set(groups.map(\.id))
                        )
                        .id(search.isEmpty)
                    }
                }

                if let coverage {
                    ScanCoverage(items: coverage)
                }
            }
            .padding(Spacing.large)
        }
    }

    private func openCategory(_ category: DiskCategory) {
        guard let largest = store.findings(for: .disk).filter({ $0.category == category }).byReclaimable.first else {
            return
        }

        onFocus(largest)
    }

    private func openPrivacySettings() {
        AccessActions.openPrivacySettings()
        isAwaitingRestart = true
    }

    private func relaunch() {
        Task { await AccessActions.relaunch() }
    }
}
