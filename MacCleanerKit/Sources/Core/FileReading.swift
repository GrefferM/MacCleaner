import Foundation

public protocol FileReading: Sendable {
    func exists(_ url: URL) -> Bool
    func contents(of directory: URL) throws -> [URL]
    func data(at url: URL) throws -> Data
    func canOpen(_ url: URL) -> Bool
    func allocatedSize(of url: URL) throws -> SizeMeasurement
    func directories(named name: String, in root: URL, excluding excluded: [URL]) throws -> [URL]
    func lastUsed(_ url: URL) -> Date?
}

extension FileReading {
    public func lastUsed(_ url: URL) -> Date? { nil }

    public func directories(named name: String, in root: URL, excluding excluded: [URL]) throws -> [URL] {
        let skipped = Set(excluded.map(\.components))

        return try ((try? contents(of: root)) ?? []).flatMap { url -> [URL] in
            try Task.checkCancellation()

            let last = url.lastPathComponent

            guard !last.hasPrefix("."), url.pathExtension != "app",
                !skipped.contains(url.components)
            else { return [] }

            return last == name ? [url] : try directories(named: name, in: url, excluding: excluded)
        }
    }
}
