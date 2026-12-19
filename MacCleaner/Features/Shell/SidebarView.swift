import SwiftUI

struct SidebarView: View {
    @Environment(ScanStore.self) private var store
    @Binding var selection: Screen?

    var body: some View {
        List(selection: $selection) {
            row(.overview)

            Section(String(localized: .sidebarScanners)) {
                ForEach(Screen.scanners, id: \.self, content: row)
            }

            Section(String(localized: .sidebarSummary)) {
                row(.report)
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

        let ids = screen.scannerIDs

        if ids.contains(where: { store.state(for: $0).isScanning }) { return .scanning }

        if ids.contains(where: { store.state(for: $0).isFinished }) {
            return .value(screen.result(store.findings(for: ids)).value)
        }

        if screen.needsFullDiskAccess && !store.hasFullDiskAccess { return .locked }

        return .none
    }
}

private struct SidebarAccessory: View {
    enum Kind {
        case none
        case scanning
        case value(String)
        case locked
    }

    let kind: Kind

    var body: some View {
        switch kind {
        case .none:
            EmptyView()
        case .scanning:
            ProgressView()
                .controlSize(.mini)
                .accessibilityLabel(Text(.sidebarScanning))
        case let .value(text):
            Text(text)
                .font(.detail)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        case .locked:
            Image(systemName: "lock")
                .imageScale(.small)
                .foregroundStyle(.tertiary)
                .help(Text(.sidebarLocked))
        }
    }
}
