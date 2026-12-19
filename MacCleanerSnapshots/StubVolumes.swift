import Core
import Foundation

struct StubVolumes: VolumeReading {
    func usage(of url: URL) throws -> VolumeUsage {
        VolumeUsage(total: 494_000_000_000, available: 163_000_000_000)
    }
}
