import SwiftUI

struct SidebarView: View {
    @Environment(ScanStore.self) private var store
    @Environment(HistoryStore.self) private var history
    @Binding var selection: Screen?

    var body: some View {
        List(selection: $selection) {
            row(.overview)

            Section(String(localized: .sidebarScanners)) {
                ForEach(Screen.scanners, id: \.self, content: row)
            }

            Section(String(localized: .sidebarSummary)) {
                row(.report)
                row(.history)
            }
        }
    }

    private func row(_ screen: Screen) -> some View {
        Label {
            HStack {
                Text(screen.title)
                Spacer()
                SidebarAccessory(kind: accessory(for: screen))
            }
        } icon: {
            Image(systemName: screen.symbol)
        }
        .tag(screen)
    }

    private func accessory(for screen: Screen) -> SidebarAccessory.Kind {
        guard screen != .overview else { return .none }

        guard screen != .history else {
            let count = history.restorable.count

            return count > 0 ? .value(count.formatted()) : .none
        }

        let ids = screen.scannerIDs

        if ids.contains(where: { store.state(for: $0).isScanning }) { return .scanning }

        if ids.contains(where: { store.state(for: $0).isFinished }) {
            return .value(screen.result(store.findings(for: ids)).value)
        }

        if screen.needsFullDiskAccess && !store.hasFullDiskAccess { return .locked }

        return .none
    }
}
