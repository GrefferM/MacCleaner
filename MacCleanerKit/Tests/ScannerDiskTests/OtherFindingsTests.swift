import Core
import Foundation
@testable import ScannerDisk
import Testing
import TestSupport

struct OtherFindingsTests {
    private static let home = URL(filePath: "/Users/developer")

    private func files() throws -> StubFiles {
        let text = try #require(String(bytes: try Bundle.module.fixture("large-files", "txt"), encoding: .utf8))

        var sizes: [URL: Int64] = Dictionary(
            uniqueKeysWithValues: text.split(separator: "\n").map { line in
                let columns = line.split(separator: "\t", maxSplits: 2).map(String.init)

                return (URL(filePath: columns[2]), (Int64(columns[0]) ?? 0) * 1_024)
            }
        )

        sizes[Self.home.appending(path: "Library/Containers/big.raw")] = 90_000_000_000
        sizes[Self.home.appending(path: ".vm/disk.img")] = 20_000_000_000
        sizes[Self.home.appending(path: "Documents/shop/node_modules/blob.bin")] = 900_000_000
        sizes[Self.home.appending(path: "Documents/notes.txt")] = 4_096
        sizes[Self.home.appending(path: "Documents/Installer.dmg")] = 300_000_000

        return StubFiles(sizes: sizes)
    }

    private func findings() async throws -> [Finding] {
        try await OtherFindings(files: try files(), home: Self.home).collect()
    }

    @Test func onlyLargeFilesOutsideOtherCategories() async throws {
        let titles = try await findings().map(\.title)

        let expected = ["Посібник.pdf", "system-image.iso", "Installer.dmg"]

        #expect(titles == expected)
    }

    @Test func ownFilesAreNeverSafe() async throws {
        let result = try await findings()

        #expect(result.allSatisfy { $0.safety == .review })
        #expect(result.allSatisfy { $0.category == .other && $0.reclaimable == $0.size })
    }
}
