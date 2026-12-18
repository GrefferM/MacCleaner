import Core
import Foundation

struct StubFiles: FileReading {
    let openable: Set<URL>

    func exists(_ url: URL) -> Bool { openable.contains(url) }
    func contents(of directory: URL) throws -> [URL] { [] }
    func data(at url: URL) throws -> Data { Data() }
    func canOpen(_ url: URL) -> Bool { openable.contains(url) }
}
