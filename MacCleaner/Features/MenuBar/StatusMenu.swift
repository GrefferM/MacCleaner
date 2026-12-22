import SwiftUI

struct StatusMenu: View {
    let store: ScanStore
    let cleanup: CleanupStore
    let monitor: MonitorController

    @State private var opensAtLogin = LoginLaunch.isOn
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let quick = cleanup.quick

        Text(store.subtitle)

        Divider()

        Button(String(localized: .menuOpen), systemImage: "macwindow", action: open)

        if store.isScanning {
            Button(String(localized: .actionStop), systemImage: "stop", action: store.stop)
        } else {
            Button(String(localized: .actionScanAll), systemImage: "arrow.clockwise", action: scan)
        }

        Divider()

        Section(String(localized: .menuClean)) {
            if quick.isEmpty {
                Text(store.hasScanned ? .menuCleanNothing : .menuCleanUnscanned)
            }

            ForEach(quick) { item in
                Button(String(localized: item.title), systemImage: item.symbol) { clean(item) }
                    .disabled(store.isScanning)
            }
        }

        Divider()

        Button(String(localized: .actionOpenTrash), systemImage: "trash", action: FileActions.openTrash)

        Divider()

        Toggle(String(localized: .menuMonitor), isOn: monitorBinding)
        Toggle(String(localized: .menuLogin), isOn: loginBinding)

        Divider()

        Button(String(localized: .menuQuit), systemImage: "power") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    private var monitorBinding: Binding<Bool> {
        Binding { monitor.isShown } set: { _ in monitor.toggle() }
    }

    private var loginBinding: Binding<Bool> {
        Binding { opensAtLogin } set: { setLogin($0) }
    }

    private func open() {
        NSApp.setActivationPolicy(.regular)
        openWindow(id: MainWindow.id)
        NSApp.activate()
    }

    private func scan() {
        open()
        store.scan(Screen.overview.scannerIDs)
    }

    private func clean(_ item: QuickCleanup) {
        cleanup.open(item.findings)
        open()
    }

    private func setLogin(_ isOn: Bool) {
        LoginLaunch.set(isOn)
        opensAtLogin = LoginLaunch.isOn
    }
}
