import AppKit
@testable import MacCleaner
import Testing

struct ActiveGlassTests {
    private static let selector = NSSelectorFromString("_hasActiveAppearanceIgnoringKeyFocus")

    @Test func systemStillAsksWindow() {
        #expect(NSWindow.instancesRespond(to: Self.selector))
        #expect(ActiveGlassPanel.instancesRespond(to: Self.selector))
    }

    @Test func glassLooksActiveWithoutFocus() throws {
        let plain = try describe(NSPanel.self)
        let active = try describe(ActiveGlassPanel.self)

        try Snapshot.record("PLAIN\n\(plain)\n\nACTIVE\n\(active)", name: "glass-layers")

        #expect(plain != active)
    }

    private func describe(_ type: NSPanel.Type) throws -> String {
        let panel = type.init(
            contentRect: CGRect(x: 0, y: 0, width: 344, height: 344),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        let glass = NSGlassEffectView(frame: CGRect(x: 0, y: 0, width: 344, height: 344))

        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.isReleasedWhenClosed = false
        panel.appearance = NSAppearance(named: .darkAqua)
        glass.style = .clear
        glass.cornerRadius = 28
        panel.contentView = glass
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        panel.displayIfNeeded()
        CATransaction.flush()
        RunLoop.main.run(until: .now + 0.5)

        defer { panel.close() }

        return dump(try #require(glass.layer), depth: 0)
    }

    private func dump(_ layer: CALayer, depth: Int) -> String {
        let filters = (layer.filters ?? []).map { "\($0)" }.joined(separator: ",")
        let indent = String(repeating: " ", count: depth)
        let own = "\(indent)\(type(of: layer)) \(layer.opacity) [\(filters)]"

        return ([own] + (layer.sublayers ?? []).map { dump($0, depth: depth + 1) }).joined(separator: "\n")
    }
}
