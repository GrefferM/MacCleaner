import Foundation

extension URL {
    var displayPath: String {
        let full = path(percentEncoded: false)
        let path = full.count > 1 && full.hasSuffix("/") ? String(full.dropLast()) : full
        let home = URL.homeDirectory.path(percentEncoded: false)

        guard path.hasPrefix(home) else { return path }

        return "~/" + path.dropFirst(home.count).drop { $0 == "/" }
    }
}
