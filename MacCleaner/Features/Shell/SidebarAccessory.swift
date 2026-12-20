import SwiftUI

struct SidebarAccessory: View {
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
