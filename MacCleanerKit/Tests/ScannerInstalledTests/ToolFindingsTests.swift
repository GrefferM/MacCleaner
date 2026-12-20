import Core
import Foundation
@testable import ScannerInstalled
import Testing

struct ToolFindingsTests {
    private static let home = URL(filePath: "/Users/developer")
    private static let now = Date(timeIntervalSince1970: 1_797_724_800)
    private static let bin = home.appending(path: "go/bin")
    private static let python = home.appending(path: ".local/share/uv/python/cpython-3.12.16-macos-aarch64-none")

    private func findings() async throws -> [Finding] {
        var files = StubFiles(sizes: [
            Self.bin.appending(path: "gopls"): 40_000_000,
            Self.bin.appending(path: "deadcode"): 9_000_000,
            Self.python: 74_000_000,
            Self.python.appending(path: "bin/python3.12"): 1,
        ])

        files.opened = [
            Self.bin.appending(path: "gopls").path(percentEncoded: false): Self.now.addingTimeInterval(-86_400),
            Self.bin.appending(path: "deadcode").path(percentEncoded: false):
                Self.now.addingTimeInterval(-200 * 86_400),
        ]

        return try await ToolFindings(files: files, home: Self.home, now: Self.now).collect()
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

    @Test func uvPythonIsOneRow() async throws {
        let python = try #require(try await findings().first { $0.source == .uvInstall })

        #expect(python.title == "Python 3.12.16")
        #expect(python.size == 74_000_000)
        #expect(python.safety == .review)
    }
}
