import Core
import Foundation
@testable import ScannerLeftovers
import Testing
import TestSupport

struct OrphanConfigFindingsTests {
    private static let home = URL(filePath: "/Users/developer")

    private func findings() async throws -> [Finding] {
        let probe = try PropertyListSerialization.data(
            fromPropertyList: ["CFBundleIdentifier": "com.setupkit.probe"],
            format: .xml,
            options: 0
        )
        var files = StubFiles(
            sizes: [
                Self.home.appending(path: ".bitlumen"): 2_000_000,
                Self.home.appending(path: ".bitlumen/lmdb/data.mdb"): 2_000_000,
                Self.home.appending(path: ".kit"): 1_000,
                Self.home.appending(path: ".kit/state"): 1_000,
                Self.home.appending(path: ".npm/_cacache/index"): 1,
                Self.home.appending(path: ".ProbeSuite/prefs.json"): 1,
                Self.home.appending(path: ".tool/bin/run"): 1,
                URL(filePath: "/usr/local/bin/npm"): 1,
            ],
            files: [URL(filePath: "/Applications/Probe Suite.app/Contents/Info.plist"): probe]
        )

        files.executables = [Self.home.appending(path: ".tool/bin/run").path(percentEncoded: false)]

        let lumen = Finding(
            id: "leftovers.app.getlumen",
            scanner: .leftovers,
            group: "",
            title: "org.getlumen.lumen-core",
            summary: "",
            owner: .missingApp("org.getlumen.lumen-core"),
            proposal: SafetyProposal(.review, because: "x")
        )

        return try await OrphanConfigFindings(files: files, home: Self.home).collect(missing: [lumen])
    }

    @Test func foldersWithoutOwnerAreOrphans() async throws {
        #expect(Set(try await findings().map(\.title)) == [".bitlumen", ".kit"])
    }

    @Test func folderOfRemovedAppIsReviewed() async throws {
        let findings = try await findings()
        let lumen = try #require(findings.first { $0.title == ".bitlumen" })
        let kit = try #require(findings.first { $0.title == ".kit" })

        #expect(lumen.safety == .review)
        #expect(lumen.reclaimable == 2_000_000)
        #expect(kit.safety == .risky)
        #expect(kit.removal == .trash)
        #expect(kit.reclaimable == nil)
    }
}
