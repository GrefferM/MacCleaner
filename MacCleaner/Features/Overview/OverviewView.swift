import Core
import SwiftUI

struct OverviewView: View {
    @Environment(ScanStore.self) private var store
    @State private var isAwaitingRestart = false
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
                color: .textTertiary,
                symbol: Screen(id).symbol,
                findings: findings
            )
        }

        return (disk + others).filter { $0.size > 0 }.byReclaimable
    }

    private var diskSegments: [DiskBar.Segment] {
        let disk = store.findings(for: .disk)

        return DiskCategory.allCases.compactMap { category in
            let bytes = disk.filter { $0.category == category }.reduce(0) { $0 + ($1.size ?? 0) }

            return bytes > 0 ? DiskBar.Segment(category: category, bytes: bytes) : nil
        }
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
                            DiskBar(segments: diskSegments, volume: volume)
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
                    TopFindingsView(
                        groups: groups,
                        isLive: store.isScanning,
                        onOpen: onOpen,
                        onFocus: onFocus
                    )
                }
            }
            .padding(Spacing.large)
        }
    }

    private func openPrivacySettings() {
        AccessActions.openPrivacySettings()
        isAwaitingRestart = true
    }

    private func relaunch() {
        Task { await AccessActions.relaunch() }
    }
}
