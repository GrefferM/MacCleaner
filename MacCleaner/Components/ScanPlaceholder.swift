import SwiftUI

struct ScanPlaceholder: View {
    let screen: Screen
    let state: ScannerState
    let nothingMessage: LocalizedStringResource
    let onScan: () -> Void

    var body: some View {
        switch state {
        case .idle:
            EmptyState(
                symbol: screen.symbol,
                title: .stateNotScanned,
                message: Text(screen.summary),
                actionTitle: .actionScan,
                action: onScan
            )
        case let .scanning(path, _):
            ScanningState(path: path)
        case .finished:
            EmptyState(
                symbol: "checkmark.circle",
                title: .stateNothingFound,
                message: Text(nothingMessage),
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
    }
}
