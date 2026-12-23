import Foundation

public struct TemporaryDirectory: ~Copyable {
    public let url: URL

    public init() throws {
        url = FileManager.default.temporaryDirectory.appending(path: "MacCleanerKitTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    @discardableResult
    public func file(_ path: String, bytes: Int) throws -> URL {
        let file = url.appending(path: path)

        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(count: bytes).write(to: file)

        return file
    }

    @discardableResult
    public func link(_ path: String, to target: URL) throws -> URL {
        let link = url.appending(path: path)

        try FileManager.default.createDirectory(at: link.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)

        return link
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }
}
