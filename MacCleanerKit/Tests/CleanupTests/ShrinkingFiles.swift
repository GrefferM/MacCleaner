import Core
import Foundation
import Synchronization

final class ShrinkingFiles: FileReading {
    private let sizes: Mutex<[Int64]>

    init(_ sizes: [Int64]) {
        self.sizes = Mutex(sizes)
    }

    func allocatedSize(of url: URL) throws -> SizeMeasurement {
        let bytes = sizes.withLock { $0.count > 1 ? $0.removeFirst() : $0[0] }

        return SizeMeasurement(bytes: bytes)
    }

    func exists(_ url: URL) -> Bool { true }
    func contents(of directory: URL) throws -> [URL] { [] }
    func data(at url: URL) throws -> Data { Data() }
    func canOpen(_ url: URL) -> Bool { true }
}
