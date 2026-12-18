import Core
import Foundation

struct StubFiles: FileReading {
    let isAccessible: Bool

    func exists(_ url: URL) -> Bool { isAccessible }
    func contents(of directory: URL) throws -> [URL] { [] }
    func data(at url: URL) throws -> Data { Data() }
    func canOpen(_ url: URL) -> Bool { isAccessible }
}
