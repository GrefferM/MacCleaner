import Core
import Foundation
@testable import ScannerDisk
import Testing
import TestSupport

struct AgentFindingsTests {
    private static let home = URL(filePath: "/Users/me")

    private static let sizes: [String: Int64] = [
        ".helper": 1_000,
        ".helper/skills/one/SKILL.md": 5,
        ".helper/settings.json": 5,
        ".helper/debug": 100,
        ".helper/debug/a.txt": 100,
        ".helper/plugins/cache/a": 50,
        ".helper/projects/first/memory/note.md": 7,
        ".helper/projects/first/a.jsonl": 200,
        ".helper/projects/second": 300,
        ".helper/projects/second/b.jsonl": 300,
        ".helper/work/repo/.git/HEAD": 1,
        ".helper/work/repo/logs/a": 9,
        ".local/share/helper": 60,
        ".local/share/helper/versions/1.9.0": 10,
        ".local/share/helper/versions/1.10.0": 20,
        ".local/share/helper/versions/1.11.0": 30,
        ".local/share/helper/versions/bundles/1.8.0@ab": 5,
        ".local/share/helper/versions/bundles/1.12.0@cd": 5,
        "Library/Application Support/JetBrains/skills/logs/a": 5,
        "Library/Developer/ToolMCP/DerivedData": 30,
        "Library/Developer/ToolMCP/DerivedData/ModuleCache.noindex/a": 30,
        "Library/Application Support/Helper": 5_000,
        "Library/Application Support/Helper/GPUCache": 40,
        "Library/Application Support/Helper/GPUCache/a": 40,
        "Library/Application Support/Helper/vm_bundles": 4_000,
        "Library/Application Support/Helper/vm_bundles/x/rootfs.img": 4_000,
        "Library/Logs/Helper": 15,
        "Library/Logs/Helper/a.log": 15,
        "Library/Developer/ToolMCP": 500,
        "Library/Developer/ToolMCP/workspaces/w/test-products": 450,
        "Library/Developer/ToolMCP/workspaces/w/test-products/a.xctestproducts/b": 450,
        ".ordinary/logs/a": 10,
        "Library/Application Support/Editor/logs/a": 10,
    ]

    private static let outputs: [AllowedCommand: String] = [
        .processes: "  12  0.0  100 /Users/me/.local/share/helper/versions/1.10.0"
    ]

    private func agents() async throws -> [Finding] {
        try await AgentFindings(
            files: StubFiles(home: Self.home, sizes: Self.sizes),
            runner: StubRunner(outputs: Self.outputs),
            home: Self.home
        )
        .collect()
    }

    private func part(_ kind: AgentPart.Kind, of agent: String, in folder: String) async throws -> Finding {
        let finding = try #require(try await agents().first { $0.title == agent })
        let title = String(localized: kind.title)

        return try #require(finding.children?.first { $0.title == title && $0.subtitle == folder })
    }

    @Test func recognizesAgentsByContent() async throws {
        let agents = try await agents()

        #expect(agents.map(\.title) == ["Helper", "ToolMCP"])
        #expect(agents.allSatisfy { $0.category == .agents && $0.removal == .parts })
    }

    @Test func historyLeavesMemoryAlone() async throws {
        let history = try await part(.history, of: "Helper", in: "~/.helper")

        #expect(history.safety == .review)
        #expect(history.size == 500)
        #expect(
            history.paths.map { $0.tildePath(home: Self.home) } == [
                "~/.helper/projects/first/a.jsonl", "~/.helper/projects/second",
            ]
        )
    }

    @Test func settingsAreNeverOffered() async throws {
        let rest = try await part(.rest, of: "Helper", in: "~/.helper")
        let parts = try await agents().flatMap { $0.children ?? [] }
        let offered = parts.filter { $0.safety != .protected }.flatMap(\.paths).map { $0.path() }
        let kept = ["plugins", "skills", "memory", "repo"]

        #expect(rest.safety == .protected && rest.removal == .unsupported && rest.reclaimable == 0)
        #expect(!offered.contains { path in kept.contains(where: path.contains) })
    }

    @Test func newestAndRunningVersionsStay() async throws {
        let versions = try await part(.versions, of: "Helper", in: "~/.local/share/helper")

        #expect(versions.paths.map(\.lastPathComponent) == ["1.9.0", "1.8.0@ab"])
        #expect(versions.safety == .safe)
    }

    @Test func machinesNeedTheAppClosed() async throws {
        let machines = try await part(.machines, of: "Helper", in: "~/Library/Application Support/Helper")

        #expect(machines.flags == [.needsQuit])
        #expect(machines.safety == .review && machines.size == 4_000)
    }

    @Test func buildsAndLogsAreSafe() async throws {
        let builds = try await part(.builds, of: "ToolMCP", in: "~/Library/Developer/ToolMCP")
        let logs = try await part(.temporary, of: "Helper", in: "~/Library/Logs/Helper")

        #expect(builds.safety == .safe && builds.size == 480)
        #expect(logs.safety == .safe && logs.size == 15)
    }
}
