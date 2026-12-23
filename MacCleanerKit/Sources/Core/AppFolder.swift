import Foundation

public struct AppFolder: Sendable {
    private static let system = "Utilities"
    private static let metadata: Set<String> = [".DS_Store", ".localized"]

    private let files: any FileReading
    private let roots: [URL]

    public init(files: any FileReading, home: URL) {
        self.files = files
        roots = [URL(filePath: "/Applications"), home.appending(path: "Applications")]
    }

    public func leftovers() -> [URL] {
        roots.flatMap { files.children(of: $0) }.filter { isLeftover($0) }
    }

    public func enclosing(_ app: URL) -> URL? {
        let folder = app.deletingLastPathComponent()

        return isLeftover(folder, after: app) ? folder : nil
    }

    public func isLeftover(_ folder: URL, after app: URL? = nil) -> Bool {
        let parent = folder.standardizedFileURL.deletingLastPathComponent().components

        guard roots.contains(where: { $0.components == parent }),
            folder.pathExtension != "app",
            folder.lastPathComponent != Self.system,
            files.linkDestination(folder) == nil,
            let contents = try? files.contents(of: folder)
        else { return false }

        return contents.allSatisfy { isLeftover(item: $0, after: app) }
    }

    private func isLeftover(item: URL, after app: URL?) -> Bool {
        if Self.metadata.contains(item.lastPathComponent) || item.components == app?.components { return true }

        guard let target = files.linkDestination(item) else { return false }

        return !files.exists(target) || app.map(target.isInside) == true
    }
}
