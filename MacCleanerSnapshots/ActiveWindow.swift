import AppKit

final class ActiveWindow: NSWindow {
    @objc(_hasActiveAppearanceIgnoringKeyFocus)
    private var drawsAsActive: Bool { true }

    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
}
