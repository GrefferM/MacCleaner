import Core
import Foundation
import Testing

struct VolumeUsageTests {
    @Test func homeVolumeReportsCapacity() throws {
        let usage = try ReadOnlyFS().usage(of: .homeDirectory)

        #expect(usage.total > 0)
        #expect(usage.available > 0)
        #expect(usage.available <= usage.total)
    }
}
