import Foundation

struct ToolHome {
    let name: String
    var roots: [URL]
    var links: [URL] = []
    var executables: [(url: URL, depth: Int)]
    let isGit: Bool
    let isAppNamed: Bool

    var title: String {
        roots[0].lastPathComponent.drop { $0 == "." }.description
    }

    var main: URL? {
        links.first
            ?? executables.first { $0.url.lastPathComponent.lowercased() == name }?.url
            ?? executables.first { $0.url.lastPathComponent.lowercased().hasPrefix(name) }?.url
            ?? executables.filter { $0.url.deletingLastPathComponent().lastPathComponent == "bin" }
                .min { $0.depth < $1.depth }?.url
            ?? executables.min { $0.depth < $1.depth }?.url
    }

    func contains(_ url: URL) -> Bool {
        roots.contains { url.isSameOrInside($0) }
    }

    static func normalized(_ name: String) -> String {
        name.lowercased().filter { $0.isLetter || $0.isNumber }
    }
}
