import AppKit

class ActiveGlassPanel: NSPanel {
    @objc(_hasActiveAppearanceIgnoringKeyFocus)
    private var drawsAsActive: Bool { true }

    func setGlass(_ content: NSView, cornerRadius: CGFloat) {
        let glass = NSGlassEffectView()

        glass.style = .clear
        glass.cornerRadius = cornerRadius
        glass.contentView = content
        contentView = glass
    }
}
