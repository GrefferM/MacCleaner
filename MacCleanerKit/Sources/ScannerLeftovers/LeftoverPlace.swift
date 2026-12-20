import Foundation

struct LeftoverPlace {
    static let all = [
        LeftoverPlace(folder: "Application Support", suffixes: []),
        LeftoverPlace(folder: "Containers", suffixes: []),
        LeftoverPlace(folder: "Group Containers", suffixes: []),
        LeftoverPlace(folder: "Application Scripts", suffixes: []),
        LeftoverPlace(folder: "Preferences", suffixes: ["plist"]),
        LeftoverPlace(folder: "Saved Application State", suffixes: ["savedState"]),
        LeftoverPlace(folder: "HTTPStorages", suffixes: ["", "binarycookies"]),
        LeftoverPlace(folder: "WebKit", suffixes: []),
        LeftoverPlace(folder: "Cookies", suffixes: ["binarycookies"]),
    ]

    let folder: String
    let suffixes: Set<String>

    func identifier(of url: URL) -> String? {
        let ext = url.pathExtension

        if !ext.isEmpty, suffixes.contains(ext) {
            return BundleIdentifier.normalized(url.deletingPathExtension().lastPathComponent)
        }

        return suffixes.isEmpty || suffixes.contains("") ? BundleIdentifier.normalized(url.lastPathComponent) : nil
    }
}
