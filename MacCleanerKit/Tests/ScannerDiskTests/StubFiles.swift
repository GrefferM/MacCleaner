import Core
import Foundation

struct StubFiles: FileReading {
    var sizes: [URL: Int64] = [:]

    func exists(_ url: URL) -> Bool { sizes[url] != nil }
    func contents(of directory: URL) throws -> [URL] { [] }
    func data(at url: URL) throws -> Data { Data() }
    func canOpen(_ url: URL) -> Bool { sizes[url] != nil }

    func allocatedSize(of url: URL) throws -> SizeMeasurement {
        guard let bytes = sizes[url] else { throw CocoaError(.fileNoSuchFile) }

        return SizeMeasurement(bytes: bytes)
    }
}
