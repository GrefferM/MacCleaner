import AppKit

extension WidgetGrid {
    static let widgetLevel = 2
    private static let owner = "com.apple.notificationcenterui"

    init(screen: NSScreen) {
        let area = Self.flipped(screen.visibleFrame)

        self.init(area: area, occupied: Self.widgets().filter(area.intersects))
    }

    static func flipped(_ frame: CGRect) -> CGRect {
        let height = NSScreen.screens.first?.frame.height ?? 0

        return CGRect(x: frame.minX, y: height - frame.maxY, width: frame.width, height: frame.height)
    }

    private static func widgets() -> [CGRect] {
        let desktop = Int(CGWindowLevelForKey(.desktopIconWindow))
        let owners = Set(NSRunningApplication.runningApplications(withBundleIdentifier: owner).map(\.processIdentifier))
        let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[CFString: Any]] ?? []

        return frames(in: list, owners: owners, level: desktop + widgetLevel)
    }

    static func frames(in list: [[CFString: Any]], owners: Set<pid_t>, level: Int) -> [CGRect] {
        list.compactMap { info in
            guard let pid = info[kCGWindowOwnerPID] as? pid_t, owners.contains(pid),
                let layer = info[kCGWindowLayer] as? Int, layer <= level,
                let alpha = info[kCGWindowAlpha] as? Double, alpha > 0,
                let bounds = info[kCGWindowBounds] as? [String: Any]
            else { return nil }

            return CGRect(dictionaryRepresentation: bounds as CFDictionary)
        }
    }
}
