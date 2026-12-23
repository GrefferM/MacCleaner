import Core
import Foundation

public struct StubFiles: FileReading {
    private var sizes: [String: Int64] = [:]
    private var files: [String: Data] = [:]
    private var directories: [String: [URL]] = [:]
    public var used: [URL: Date] = [:]
    public var opened: [String: Date] = [:]
    public var births: [String: Date] = [:]
    public var changes: [String: Date] = [:]
    public var executables: Set<String> = []
    public var links: [String: URL] = [:]
    public var signatures: [String: Signature] = [:]

    public init(sizes: [URL: Int64] = [:], files: [URL: Data] = [:]) {
        self.sizes = Dictionary(uniqueKeysWithValues: sizes.map { (Self.key($0.key), $0.value) })
        self.files = Dictionary(uniqueKeysWithValues: files.map { (Self.key($0.key), $0.value) })

        var children: [String: Set<String>] = [:]

        for path in Array(self.sizes.keys) + Array(self.files.keys) {
            var child = URL(filePath: path)

            while child.pathComponents.count > 1 {
                let parent = child.deletingLastPathComponent()

                children[Self.key(parent), default: []].insert(Self.key(child))
                child = parent
            }
        }

        directories = children.mapValues { $0.sorted().map { URL(filePath: $0) } }
    }

    public init(home: URL, sizes relative: [String: Int64]) {
        self.init(sizes: Dictionary(uniqueKeysWithValues: relative.map { (home.appending(path: $0.key), $0.value) }))
    }

    private static func key(_ url: URL) -> String {
        let path = url.path(percentEncoded: false)

        return path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
    }

    public func exists(_ url: URL) -> Bool {
        let key = Self.key(url)

        return sizes[key] != nil || files[key] != nil || directories[key] != nil
    }

    public func contents(of directory: URL) throws -> [URL] { directories[Self.key(directory)] ?? [] }
    public func lastUsed(_ url: URL) -> Date? { used.first { Self.key($0.key) == Self.key(url) }?.value }
    public func lastOpened(_ url: URL) -> Date? { opened[Self.key(url)] }
    public func created(_ url: URL) -> Date? { births[Self.key(url)] }
    public func modified(_ url: URL) -> Date? { changes[Self.key(url)] }
    public func isExecutable(_ url: URL) -> Bool { executables.contains(Self.key(url)) }
    public func resolved(_ url: URL) -> URL { links[Self.key(url)] ?? url }
    public func linkDestination(_ url: URL) -> URL? { links[Self.key(url)] }
    public func signature(of url: URL) -> Signature? { signatures[Self.key(url)] }
    public func canOpen(_ url: URL) -> Bool { exists(url) }

    public func data(at url: URL) throws -> Data {
        guard let data = files[Self.key(url)] else { throw CocoaError(.fileNoSuchFile) }

        return data
    }

    public func allocatedSize(of url: URL) throws -> SizeMeasurement {
        guard let bytes = sizes[Self.key(url)] else { throw CocoaError(.fileNoSuchFile) }

        return SizeMeasurement(bytes: bytes)
    }
}
