import Core
import SwiftUI

struct OverviewView: View {
    @Environment(ScanStore.self) private var store
    @State private var isAwaitingRestart = false
    let onScan: () -> Void
    let onOpen: (Screen) -> Void

    private static let topCount = 5

    private var topFindings: [Finding] {
        Array(
            store.findings
                .filter { $0.rankBytes > 0 }
                .sorted { $0.rankBytes > $1.rankBytes }
                .prefix(Self.topCount)
        )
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
                        findings: topFindings,
                        isLive: store.isScanning,
                        onOpen: onOpen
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
