import AppKit
import SwiftUI

enum Snapshot {
    static let defaultSize = CGSize(width: 1200, height: 780)
    static let minimumSize = CGSize(width: 960, height: 620)

    static let layoutDelay = Duration.milliseconds(600)
    private static let offscreenOrigin = CGPoint(x: -20_000, y: -20_000)

    private static let directory = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appending(path: "snapshots")

    static func record(
        _ name: String,
        size: CGSize = defaultSize,
        isWindowed: Bool = true,
        settle: Duration = layoutDelay,
        content: some View
    ) async throws {
        for (suffix, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            let png = try await render(
                content,
                size: size,
                isWindowed: isWindowed,
                settle: settle,
                appearance: appearance
            )

            try write(png, name: "\(name)-\(suffix)-\(Int(size.width))x\(Int(size.height))")
        }
    }

    static func render(
        _ content: some View,
        size: CGSize,
        isWindowed: Bool = true,
        settle: Duration = layoutDelay,
        appearance: NSAppearance.Name
    ) async throws -> Data {
        let style: NSWindow.StyleMask = isWindowed
            ? [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            : [.borderless]

        let window = ActiveWindow(
            contentRect: CGRect(origin: offscreenOrigin, size: size),
            styleMask: style,
            backing: .buffered,
            defer: false
        )

        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: appearance)

        let host = NSHostingView(rootView: content)

        host.sceneBridgingOptions = [.toolbars, .title]
        host.sizingOptions = []
        window.contentView = host
        window.setContentSize(size)
        window.orderFrontRegardless()
        defer { window.close() }
        try await Task.sleep(for: settle)

        let view = window.contentView?.superview ?? host

        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            throw SnapshotError.renderFailed
        }

        view.cacheDisplay(in: view.bounds, to: bitmap)

        guard let png = bitmap.representation(using: .png, properties: [:]) else {
            throw SnapshotError.encodingFailed
        }

        return png
    }

    static func record(_ text: String, name: String, ext: String = "tsv") throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: directory.appending(path: "\(name).\(ext)"))
    }

    static func write(_ png: Data, name: String) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try png.write(to: directory.appending(path: "\(name).png"))
    }
}
