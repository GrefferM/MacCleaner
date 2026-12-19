import Core
import SwiftUI

struct DiskView: View {
    @Environment(ScanStore.self) private var store
    let onScan: () -> Void

    var body: some View {
        let findings = store.findings(for: .disk)

        if findings.isEmpty {
            switch store.states[.disk] ?? .idle {
            case .idle:
                EmptyState(
                    symbol: Screen.disk.symbol,
                    title: .stateNotScanned,
                    message: Text(Screen.disk.summary),
                    actionTitle: .actionScan,
                    action: onScan
                )
            case let .scanning(path, _):
                ScanningState(path: path)
            case .finished:
                EmptyState(
                    symbol: "checkmark.circle",
                    title: .stateNothingFound,
                    message: Text(.diskNothingMessage),
                    actionTitle: .actionScanAgain,
                    action: onScan
                )
            case let .failed(reason):
                EmptyState(
                    symbol: "exclamationmark.triangle",
                    title: .stateFailed,
                    message: Text(reason),
                    actionTitle: .actionRetry,
                    action: onScan
                )
            }
        } else {
            FindingTable(findings: findings)
        }
    }
}
