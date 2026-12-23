import Core
import Foundation

struct StubVolumes: VolumeReading {
    var available: Int64 = 163_000_000_000

    func usage(of url: URL) throws -> VolumeUsage {
        VolumeUsage(total: 494_000_000_000, available: available)
    }
}
