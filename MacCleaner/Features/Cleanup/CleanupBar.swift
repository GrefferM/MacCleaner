import Core
import SwiftUI

struct CleanupBar: View {
    @Environment(CleanupStore.self) private var cleanup
    @Environment(ScanStore.self) private var scans

    var body: some View {
        let findings = cleanup.markedFindings

        if !findings.isEmpty {
            SelectionBar(
                count: findings.count,
                size: findings.reduce(0) { $0 + $1.removableBytes },
                parts: parts(findings),
                title: findings.contains { $0.command != nil } ? .cleanupCleanMarked : .cleanupMoveMarked,
                isEnabled: !scans.isScanning,
                onClear: cleanup.clear,
                onMove: cleanup.open
            )
            .padding(.bottom, Spacing.regular)
        }
    }

    private func parts(_ findings: [Finding]) -> String {
        ScannerID.allCases.compactMap { id -> String? in
            let count = findings.count { $0.scanner == id }

            guard count > 0 else { return nil }

            return String(localized: .cleanupMarkedPart(screen: String(localized: Screen(id).title), count: count))
        }
        .joined(separator: ", ")
    }
}
