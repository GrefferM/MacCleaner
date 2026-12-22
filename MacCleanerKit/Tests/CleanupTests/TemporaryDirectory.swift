import Foundation

struct TemporaryDirectory: ~Copyable {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory.appending(path: "MacCleanerKitTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    @discardableResult
    func file(_ path: String, bytes: Int) throws -> URL {
        let file = url.appending(path: path)

        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(count: bytes).write(to: file)

        return file
    }

    @discardableResult
    func link(_ path: String, to target: URL) throws -> URL {
        let link = url.appending(path: path)

        try FileManager.default.createDirectory(at: link.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)

        return link
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }
}
