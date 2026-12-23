import Core
import Foundation
@testable import ScannerDisk
import Testing
import TestSupport

struct NodeModulesFindingsTests {
    private let home = URL(filePath: "/Users/test")

    private var sizes: [String: Int64] {
        [
            "Documents/shop/node_modules": 900_000_000,
            "Documents/shop/node_modules/left-pad/node_modules": 1_000,
            "Documents/old/node_modules": 300_000_000,
            "Documents/loose/node_modules": 50_000_000,
            "Library/Application Support/Code/node_modules": 80_000_000,
            ".vspad/extensions/tool/node_modules": 40_000_000,
            "Applications/Tool.app/Contents/node_modules": 30_000_000,
        ]
    }

    private var manifests: [String] {
        [
            "Documents/shop/package.json", "Documents/shop/package-lock.json", "Documents/old/package.json",
            "Library/Application Support/Code/package.json", ".vspad/extensions/tool/package.json",
            "Applications/Tool.app/Contents/package.json",
        ]
    }

    private func findings() async throws -> [Finding] {
        let sizes = Dictionary(uniqueKeysWithValues: sizes.map { (home.appending(path: $0.key), $0.value) })
        let files = Dictionary(uniqueKeysWithValues: manifests.map { (home.appending(path: $0), Data()) })

        return try await NodeModulesFindings(files: StubFiles(sizes: sizes, files: files), home: home).collect()
    }

    @Test func projectsAreFoundOutsideLibraryAndHiddenFolders() async throws {
        #expect(try await findings().map(\.title) == ["shop", "old"])
    }

    @Test func lockFileMakesItSafe() async throws {
        let result = try await findings()

        #expect(result.map(\.safety) == [.safe, .review])
        #expect(result.first?.facts.first?.facts.map(\.value) == ["~/Documents/shop", "package-lock.json"])
        #expect(result.last?.facts.first?.facts.last?.value == "немає")
    }

    @Test func nestedNodeModulesAreNotSeparateRows() async throws {
        let paths = try await findings().flatMap(\.paths).map { $0.path(percentEncoded: false) }

        #expect(paths == ["/Users/test/Documents/shop/node_modules", "/Users/test/Documents/old/node_modules"])
    }

    @Test func allFindingsAreNodeModules() async throws {
        let result = try await findings()

        #expect(result.allSatisfy { $0.category == .node && $0.group == "node_modules" && $0.reclaimable == $0.size })
    }
}
