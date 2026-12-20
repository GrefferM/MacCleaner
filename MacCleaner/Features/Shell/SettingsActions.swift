import AppKit

enum SettingsActions {
    static func open(_ url: URL) {
        NSWorkspace.shared.open(url)
    }
}
