import Foundation

public protocol FileReading: Sendable {
    func exists(_ url: URL) -> Bool
    func contents(of directory: URL) throws -> [URL]
    func data(at url: URL) throws -> Data
    func canOpen(_ url: URL) -> Bool
    func allocatedSize(of url: URL) throws -> SizeMeasurement
}
