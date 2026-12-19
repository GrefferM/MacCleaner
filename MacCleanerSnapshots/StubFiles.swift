import Core
import Foundation

struct StubFiles: FileReading {
    let isAccessible: Bool

    func exists(_ url: URL) -> Bool { true }

    func contents(of directory: URL) throws -> [URL] {
        guard isAccessible else { throw CocoaError(.fileReadNoPermission) }

        return []
    }

    func data(at url: URL) throws -> Data { Data() }
    func canOpen(_ url: URL) -> Bool { isAccessible }
    func allocatedSize(of url: URL) throws -> SizeMeasurement { SizeMeasurement(bytes: 0) }
}
