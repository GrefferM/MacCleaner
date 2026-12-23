import Foundation

extension URL {
    public var components: [String] { standardizedFileURL.pathComponents }

    public var itemPath: String {
        let path = path(percentEncoded: false)

        return path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
    }

    public func isInside(_ ancestor: URL) -> Bool {
        let path = components
        let root = ancestor.components

        return path.count > root.count && path.starts(with: root)
    }

    public func isSameOrInside(_ ancestor: URL) -> Bool {
        components == ancestor.components || isInside(ancestor)
    }

    public func tildePath(home: URL) -> String {
        guard isSameOrInside(home) else { return "/" + components.dropFirst().joined(separator: "/") }

        return (["~"] + components.dropFirst(home.components.count)).joined(separator: "/")
    }
}
