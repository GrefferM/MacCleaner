import Core
import Foundation

struct PathGuard: Sendable {
    private static let sealed: Set<String> = [".ssh", ".gnupg", ".trash"]

    private static let sealedLibrary: Set<String> = [
        "accounts", "calendars", "cloudstorage", "contacts", "keychains", "mail", "messages", "mobile documents",
        "photos", "safari",
    ]

    let files: any FileReading
    let home: URL

    func obstacle(at url: URL, after app: URL? = nil) -> CleanupObstacle? {
        if isApplication(url) || AppFolder(files: files, home: home).isLeftover(url, after: app) { return nil }

        guard url.isInside(home) else { return .outsideHome }

        guard !isShared(relative(url, to: home), isFolder: isFolder(url)) else { return .sharedFolder }

        return isBehindLink(url) ? .behindLink : nil
    }

    private func isApplication(_ url: URL) -> Bool {
        let parent = url.standardizedFileURL.deletingLastPathComponent()
        let folder = Array(parent.components.dropFirst())

        return url.pathExtension == "app"
            && folder.first == "Applications"
            && folder.count <= 2
            && !folder.contains { $0.hasSuffix(".app") }
            && files.resolved(parent).components == parent.components
    }

    private func isShared(_ path: [String], isFolder: Bool) -> Bool {
        let names = path.map { $0.lowercased() }
        let root = names[0]

        guard !Self.sealed.contains(root) else { return true }

        switch root {
        case "library": return names.count < 3 || Self.sealedLibrary.contains(names[1])
        case ".local": return names.count < 3
        case ".config", ".cache": return names.count < 2
        default: return names.count < 2 && !root.hasPrefix(".") && isFolder
        }
    }

    private func isFolder(_ url: URL) -> Bool {
        files.identity(of: url)?.kind != FileAttributeType.typeRegular.rawValue
    }

    private func isBehindLink(_ url: URL) -> Bool {
        let parent = url.standardizedFileURL.deletingLastPathComponent()
        let realParent = files.resolved(parent)
        let realHome = files.resolved(home)

        guard realParent.isSameOrInside(realHome) else { return true }

        return relative(realParent, to: realHome) != relative(parent, to: home)
    }

    private func relative(_ url: URL, to root: URL) -> [String] {
        Array(url.components.dropFirst(root.components.count))
    }
}
