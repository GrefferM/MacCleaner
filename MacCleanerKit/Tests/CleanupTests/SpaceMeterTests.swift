@testable import Cleanup
import Foundation
import Testing

struct SpaceMeterTests {
    private func freed(_ sizes: [Int64]) async -> Int64? {
        let meter = SpaceMeter(
            files: ShrinkingFiles(sizes),
            url: URL(filePath: "/Docker.raw"),
            interval: .milliseconds(1),
            attempts: 6
        )

        return await meter.freed(since: 100)
    }

    @Test func waitsUntilFileStopsShrinking() async {
        #expect(await freed([100, 100, 80, 40, 40]) == 60)
    }

    @Test func givesNothingWhenFileDoesNotShrink() async {
        #expect(await freed([100]) == nil)
        #expect(await freed([110, 120]) == nil)
    }
}
