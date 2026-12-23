import Core
import Foundation
@testable import ScannerDisk
import Testing
import TestSupport

struct PackageCachesTests {
    private static let outputs: [AllowedCommand: String] = [
        .npmCache: "/Users/developer/.npm\n",
        .goCaches: "/Users/developer/go/pkg/mod\n/Users/developer/Library/Caches/go-build\n",
        .pipCache: "/Users/developer/Library/Caches/pip\n",
        .brewCache: "/Users/developer/Library/Caches/Homebrew\n",
        .uvCache: "/Users/developer/.cache/uv\n",
    ]

    private static let outside: [URL: Int64] = [
        URL(filePath: "/Users/developer/.npm"): 530_579_456,
        URL(filePath: "/Users/developer/go/pkg/mod"): 343_932_928,
        URL(filePath: "/Users/developer/.cache"): 1,
    ]

    private func reported(_ outputs: [AllowedCommand: String]) async -> [ReportedCache] {
        await PackageCaches(runner: StubRunner(outputs: outputs), home: SampleMac.home).collect()
    }

    private func findings(_ outputs: [AllowedCommand: String] = outputs) async throws -> [Finding] {
        let files = try SampleMac.files(extra: Self.outside)

        return try await CacheFindings(files: files, home: SampleMac.home, reported: await reported(outputs)).collect()
    }

    private func finding(at path: String, in findings: [Finding]) throws -> Finding {
        try #require(findings.first { $0.paths.first?.path(percentEncoded: false) == path })
    }

    @Test func cacheOutsideCacheFoldersIsFound() async throws {
        let all = try await findings()
        let npm = try finding(at: "/Users/developer/.npm", in: all)
        let modules = try finding(at: "/Users/developer/go/pkg/mod", in: all)

        #expect(npm.title == "npm")
        #expect(npm.safety == .safe)
        #expect(npm.owner == .tool("npm"))
        #expect(npm.reclaimable == 530_579_456)
        #expect(npm.facts.first?.facts.last?.value == "шлях назвав сам інструмент: npm config get cache")
        #expect(modules.title == "go")
        #expect(modules.category == .caches)
    }

    @Test func reportedFolderGetsToolAsOwner() async throws {
        let all = try await findings()
        let homebrew = try finding(at: "/Users/developer/Library/Caches/Homebrew", in: all)
        let pip = try finding(at: "/Users/developer/Library/Caches/pip", in: all)

        #expect(homebrew.title == "Homebrew")
        #expect(homebrew.safety == .safe)
        #expect(homebrew.owner == .tool("brew"))
        #expect(homebrew.facts.first?.facts.last?.value == "шлях назвав сам інструмент: brew --cache")
        #expect(pip.facts.first?.facts.last?.value == "шлях назвав сам інструмент: pip3 cache dir")
        #expect(all.filter { $0.title == "Homebrew" }.count == 1)
    }

    @Test func cacheRootIsNeverAFinding() async throws {
        let all = try await findings([.uvCache: "/Users/developer/.cache\n"])

        #expect(!all.contains { $0.paths.first?.path(percentEncoded: false) == "/Users/developer/.cache" })
    }

    @Test func pathsOutsideHomeAreIgnored() async {
        let outputs: [AllowedCommand: String] = [
            .npmCache: "/tmp/npm\n", .brewCache: "Homebrew\n", .uvCache: "/Users/developer\n",
        ]

        #expect(await reported(outputs).isEmpty)
    }

    @Test func missingToolsAreSkipped() async {
        #expect(await reported([:]).isEmpty)
    }
}
