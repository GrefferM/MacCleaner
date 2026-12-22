import AppKit

enum MainWindow {
    static let id = "main"

    static func owns(_ window: NSWindow) -> Bool {
        window.identifier?.rawValue.hasPrefix(id) == true
    }
}
