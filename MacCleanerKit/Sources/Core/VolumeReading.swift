import Foundation

public protocol VolumeReading: Sendable {
    func usage(of url: URL) throws -> VolumeUsage
}
