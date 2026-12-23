import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    var onLaunch: () -> Void = {}

    func applicationDidFinishLaunching(_ notification: Notification) {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowWillClose),
            name: NSWindow.willCloseNotification,
            object: nil
        )

        onLaunch()

        if LoginLaunch.isCurrentLaunch {
            stayInMenuBar()
        }
    }

    private func stayInMenuBar() {
        NSApp.setActivationPolicy(.accessory)

        DispatchQueue.main.async {
            NSApp.windows.filter(MainWindow.owns).forEach { $0.close() }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        sender.setActivationPolicy(.regular)

        return true
    }

    @objc private func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, MainWindow.owns(window) else { return }

        NSApp.setActivationPolicy(.accessory)
    }
}
