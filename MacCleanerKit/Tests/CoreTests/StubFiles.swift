import Core
import Foundation

struct StubFiles: FileReading {
    var existing: Set<URL> = []
    var listable: Set<URL> = []

    func exists(_ url: URL) -> Bool { existing.contains(url) }

    func contents(of directory: URL) throws -> [URL] {
        guard listable.contains(directory) else { throw CocoaError(.fileReadNoPermission) }

        return []
    }

    func data(at url: URL) throws -> Data { Data() }
    func canOpen(_ url: URL) -> Bool { listable.contains(url) }
    func allocatedSize(of url: URL) throws -> SizeMeasurement { SizeMeasurement(bytes: 0) }
}
