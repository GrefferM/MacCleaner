import AppKit
import SwiftUI

final class MonitorPanel: ActiveGlassPanel {
    private static let columns = 2
    private static let rows = 2
    private static let cornerRadius: CGFloat = 28
    private static let positionKey = "monitorPosition"

    private var grip: CGPoint?
    private var isDragged = false

    init(load: LoadStore) {
        super.init(
            contentRect: CGRect(origin: .zero, size: MonitorCard.size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        let card = NSHostingView(rootView: MonitorCard(load: load))

        card.sizingOptions = []

        level = NSWindow.Level(Int(CGWindowLevelForKey(.desktopIconWindow)) + WidgetGrid.widgetLevel)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        appearance = NSAppearance(named: .darkAqua)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        setGlass(card, cornerRadius: Self.cornerRadius)

        place()
    }

    func place() {
        let saved = UserDefaults.standard.array(forKey: Self.positionKey) as? [Double]
        let point = saved.flatMap { $0.count == 2 ? CGPoint(x: $0[0], y: $0[1]) : nil }

        guard let screen = point.flatMap(screen) ?? NSScreen.screens.first else { return }

        let grid = WidgetGrid(screen: screen)

        settle(near: point ?? grid.belowWidgets(), in: grid, animate: false)
    }

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            let mouse = NSEvent.mouseLocation

            grip = CGPoint(x: mouse.x - frame.minX, y: mouse.y - frame.minY)
            isDragged = false
        case .leftMouseDragged:
            drag()
        case .leftMouseUp:
            drop()
        default:
            super.sendEvent(event)
        }
    }

    private func drag() {
        guard let grip else { return }

        let mouse = NSEvent.mouseLocation

        isDragged = true
        setFrameOrigin(CGPoint(x: mouse.x - grip.x, y: mouse.y - grip.y))
    }

    private func drop() {
        defer { grip = nil }

        guard isDragged, let screen = screen(containing: center) ?? NSScreen.screens.first else { return }

        let point = settle(near: cell(of: frame), in: WidgetGrid(screen: screen), animate: true)

        UserDefaults.standard.set([point.x, point.y].map(Double.init), forKey: Self.positionKey)
    }

    @discardableResult
    private func settle(near point: CGPoint, in grid: WidgetGrid, animate: Bool) -> CGPoint {
        let slot = grid.slot(near: point, columns: Self.columns, rows: Self.rows) ?? point

        let target = CGRect(
            x: slot.x + WidgetGrid.margin,
            y: slot.y + WidgetGrid.margin,
            width: MonitorCard.size.width,
            height: MonitorCard.size.height
        )

        let motion = animate && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

        setFrame(WidgetGrid.flipped(target), display: true, animate: motion)

        return slot
    }

    private var center: CGPoint {
        let frame = WidgetGrid.flipped(frame)

        return CGPoint(x: frame.midX, y: frame.midY)
    }

    private func cell(of frame: CGRect) -> CGPoint {
        let origin = WidgetGrid.flipped(frame).origin

        return CGPoint(x: origin.x - WidgetGrid.margin, y: origin.y - WidgetGrid.margin)
    }

    private func screen(containing point: CGPoint) -> NSScreen? {
        NSScreen.screens.first { WidgetGrid.flipped($0.frame).contains(point) }
    }
}
