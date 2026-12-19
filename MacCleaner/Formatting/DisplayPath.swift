import Foundation

extension URL {
    var displayPath: String {
        let path = path(percentEncoded: false)
        let home = URL.homeDirectory.path(percentEncoded: false)

        guard path.hasPrefix(home) else { return path }

        return "~/" + path.dropFirst(home.count).drop { $0 == "/" }
    }
}
