import Core
import Foundation
@testable import ScannerInstalled
import Testing
import TestSupport

struct GoFindingsTests {
    private static let home = URL(filePath: "/Users/developer")
    private static let now = Date(timeIntervalSince1970: 1_797_724_800)
    private static let bin = home.appending(path: "go/bin")

    private func findings() async throws -> [Finding] {
        let gopls = Self.bin.appending(path: "gopls")
        let deadcode = Self.bin.appending(path: "deadcode")
        var files = StubFiles(sizes: [gopls: 40_000_000, deadcode: 9_000_000])

        files.executables = [gopls.path(percentEncoded: false), deadcode.path(percentEncoded: false)]
        files.opened = [
            gopls.path(percentEncoded: false): Self.now.addingTimeInterval(-86_400),
            deadcode.path(percentEncoded: false): Self.now.addingTimeInterval(-200 * 86_400),
        ]

        return try await GoFindings(files: files, home: Self.home, now: Self.now).collect()
    }

    @Test func goToolsShowWhenTheyRanLast() async throws {
        let findings = try await findings()
        let deadcode = try #require(findings.first { $0.title == "deadcode" })
        let gopls = try #require(findings.first { $0.title == "gopls" })

        #expect(deadcode.flags == [.unused])
        #expect(deadcode.reclaimable == 9_000_000)
        #expect(gopls.flags.isEmpty)
        #expect(gopls.source == .goInstall)
        #expect(gopls.group == "Утиліти з go install")
    }
}
