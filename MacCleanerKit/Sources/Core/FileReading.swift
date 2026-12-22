import Foundation

public protocol FileReading: Sendable {
    func exists(_ url: URL) -> Bool
    func contents(of directory: URL) throws -> [URL]
    func data(at url: URL) throws -> Data
    func canOpen(_ url: URL) -> Bool
    func allocatedSize(of url: URL) throws -> SizeMeasurement
    func directories(named name: String, in root: URL, excluding excluded: [URL]) throws -> [URL]
    func lastUsed(_ url: URL) -> Date?
    func lastOpened(_ url: URL) -> Date?
    func created(_ url: URL) -> Date?
    func modified(_ url: URL) -> Date?
    func isExecutable(_ url: URL) -> Bool
    func isWritable(_ url: URL) -> Bool
    func resolved(_ url: URL) -> URL
    func linkDestination(_ url: URL) -> URL?
    func identity(of url: URL) -> FileIdentity?
    func signature(of url: URL) -> Signature?
    func largeItems(in root: URL, atLeast minimum: Int64, excluding excluded: [URL], skipping names: Set<String>) throws
        -> [LargeItem]
}

extension FileReading {
    public func lastUsed(_ url: URL) -> Date? { nil }

    public func lastOpened(_ url: URL) -> Date? { nil }

    public func created(_ url: URL) -> Date? { nil }

    public func modified(_ url: URL) -> Date? { nil }

    public func isExecutable(_ url: URL) -> Bool { false }

    public func isWritable(_ url: URL) -> Bool { false }

    public func resolved(_ url: URL) -> URL { url }

    public func linkDestination(_ url: URL) -> URL? { nil }

    public func identity(of url: URL) -> FileIdentity? { nil }

    public func signature(of url: URL) -> Signature? { nil }

    public func largeItems(
        in root: URL,
        atLeast minimum: Int64,
        excluding excluded: [URL],
        skipping names: Set<String>
    ) throws -> [LargeItem] {
        let skipped = Set(excluded.map(\.components))

        return try ((try? contents(of: root)) ?? []).flatMap { url -> [LargeItem] in
            try Task.checkCancellation()

            let name = url.lastPathComponent

            guard !name.hasPrefix("."), url.pathExtension != "app", !names.contains(name),
                !skipped.contains(url.components)
            else { return [] }

            let children = (try? contents(of: url)) ?? []

            guard children.isEmpty else {
                return try largeItems(in: url, atLeast: minimum, excluding: excluded, skipping: names)
            }

            guard let size = try? allocatedSize(of: url).bytes, size >= minimum else { return [] }

            return [LargeItem(url: url, size: size)]
        }
    }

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
