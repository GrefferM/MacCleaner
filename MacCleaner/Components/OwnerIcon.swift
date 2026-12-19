import AppKit
import Core
import SwiftUI

struct OwnerIcon: View {
    private enum Content {
        case app(NSImage)
        case symbol(String, isPlated: Bool)
    }

    private static let size: CGFloat = 36
    private static let radius: CGFloat = 9
    private static let symbolFont = Font.system(size: 18)
    private static let missingSymbol = "app.dashed"

    private let content: Content

    init(owner: Owner?, fallback: String) {
        content = Self.content(for: owner, fallback: fallback)
    }

    var body: some View {
        switch content {
        case let .app(image):
            Image(nsImage: image)
                .resizable()
                .interpolation(.high)
                .frame(width: Self.size, height: Self.size)
        case let .symbol(name, isPlated):
            Image(systemName: name)
                .font(Self.symbolFont)
                .foregroundStyle(isPlated ? Color.textSecondary : Color.textTertiary)
                .frame(width: Self.size, height: Self.size)
                .background(isPlated ? Color.bgSunken : .clear, in: .rect(cornerRadius: Self.radius))
        }
    }

    private static func content(for owner: Owner?, fallback: String) -> Content {
        switch owner {
        case .tool:
            .symbol("terminal", isPlated: true)
        case let .apps(apps):
            appIcon(apps).map { .app($0) } ?? .symbol(fallback, isPlated: true)
        case .missingApp:
            .symbol(hasMissingSymbol ? missingSymbol : fallback, isPlated: !hasMissingSymbol)
        case .unknown:
            .symbol("questionmark.folder", isPlated: true)
        case .macOS:
            .symbol("apple.logo", isPlated: true)
        case nil:
            .symbol(fallback, isPlated: true)
        }
    }

    private static var hasMissingSymbol: Bool {
        NSImage(systemSymbolName: missingSymbol, accessibilityDescription: nil) != nil
    }

    private static func appIcon(_ apps: [Owner.App]) -> NSImage? {
        let paths = apps
            .compactMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0.bundleID) }
            .map { $0.path(percentEncoded: false) }

        guard let first = paths.first else { return nil }

        return paths.count == 1 ? NSWorkspace.shared.icon(forFile: first) : NSWorkspace.shared.icon(forFiles: paths)
    }
}
