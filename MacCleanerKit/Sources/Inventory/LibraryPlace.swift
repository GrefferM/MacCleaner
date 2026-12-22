import Foundation

public struct LibraryPlace: Sendable {
    public static let all = [
        LibraryPlace(folder: "Application Support", suffixes: []),
        LibraryPlace(folder: "Containers", suffixes: []),
        LibraryPlace(folder: "Group Containers", suffixes: []),
        LibraryPlace(folder: "Application Scripts", suffixes: []),
        LibraryPlace(folder: "Preferences", suffixes: ["plist"]),
        LibraryPlace(folder: "Saved Application State", suffixes: ["savedState"]),
        LibraryPlace(folder: "HTTPStorages", suffixes: ["", "binarycookies"]),
        LibraryPlace(folder: "WebKit", suffixes: []),
        LibraryPlace(folder: "Cookies", suffixes: ["binarycookies"]),
    ]

    public let folder: String
    private let suffixes: Set<String>

    public init(folder: String, suffixes: Set<String>) {
        self.folder = folder
        self.suffixes = suffixes
    }

    public func identifier(of url: URL) -> String? {
        let ext = url.pathExtension

        if !ext.isEmpty, suffixes.contains(ext) {
            return BundleIdentifier.normalized(url.deletingPathExtension().lastPathComponent)
        }

        return suffixes.isEmpty || suffixes.contains("") ? BundleIdentifier.normalized(url.lastPathComponent) : nil
    }
}
