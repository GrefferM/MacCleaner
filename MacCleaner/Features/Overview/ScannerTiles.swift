import Core
import SwiftUI

struct ScannerTiles: View {
    @Environment(ScanStore.self) private var store
    let onOpen: (Screen) -> Void

    var body: some View {
        HStack(spacing: Spacing.medium) {
            ForEach(ScannerID.allCases, id: \.self) { id in
                tile(for: Screen(id), state: store.state(for: id), findings: store.findings(for: id))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func tile(for screen: Screen, state: ScannerState, findings: [Finding]) -> ScannerTile {
        let isLocked = screen.needsFullDiskAccess && !store.hasFullDiskAccess
        let symbol = isLocked ? "lock" : screen.symbol
        let open = { onOpen(screen) }

        switch state {
        case let .scanning(path, fraction):
            return ScannerTile(
                symbol: symbol,
                title: screen.title,
                value: screen.result(findings).value,
                caption: path.map { Text(verbatim: $0) } ?? Text(.tileScanning),
                isCaptionPath: path != nil,
                footer: .progress(fraction),
                action: open
            )
        case .finished:
            let result = screen.result(findings)

            return ScannerTile(
                symbol: symbol,
                title: screen.title,
                value: result.value,
                caption: Text(result.caption),
                footer: .counts(findings.leaves.safetyCounts),
                action: open
            )
        case .failed:
            return ScannerTile(
                symbol: symbol,
                title: screen.title,
                value: nil,
                caption: Text(.tileFailed),
                action: open
            )
        case .idle:
            return ScannerTile(
                symbol: symbol,
                title: screen.title,
                value: nil,
                caption: Text(isLocked ? .tileLocked : screen.tileCaption),
                action: open
            )
        }
    }
}
