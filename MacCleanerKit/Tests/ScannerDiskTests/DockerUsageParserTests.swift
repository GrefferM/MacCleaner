import Foundation
@testable import ScannerDisk
import Testing
import TestSupport

struct DockerUsageParserTests {
    private func fixture() throws -> Data {
        try Bundle.module.fixture("docker-system-df", "jsonl")
    }

    @Test func parsesUsage() throws {
        let usage = try DockerUsageParser.parse(fixture())

        #expect(usage.map(\.kind) == [.images, .containers, .volumes, .buildCache])

        #expect(
            usage[0]
                == DockerUsage(kind: .images, size: 12_400_000_000, reclaimable: 3_200_000_000, total: 14, active: 6)
        )

        #expect(usage[1].reclaimable == 850_000_000)
        #expect(usage[2].reclaimable == 240_000_000)

        #expect(
            usage[3]
                == DockerUsage(
                    kind: .buildCache, size: 5_500_000_000, reclaimable: 2_100_000_000, total: 120, active: 0
                )
        )
    }

    @Test func parsesDecimalUnits() throws {
        #expect(try DockerUsageParser.bytes("512B") == 512)
        #expect(try DockerUsageParser.bytes("1.5kB") == 1_500)
        #expect(try DockerUsageParser.bytes("2TB") == 2_000_000_000_000)
    }

    @Test func rejectsUnknownUnit() {
        #expect(throws: DockerUsageParser.ParseError.malformedSize("3XB")) {
            try DockerUsageParser.bytes("3XB")
        }
    }

    @Test func rejectsMalformedLine() {
        #expect(throws: DockerUsageParser.ParseError.malformedLine("not json")) {
            try DockerUsageParser.parse(Data("not json".utf8))
        }
    }

    @Test func emptyOutputIsEmpty() throws {
        #expect(try DockerUsageParser.parse(Data()).isEmpty)
    }
}
