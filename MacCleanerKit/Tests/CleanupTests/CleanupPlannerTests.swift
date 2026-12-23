@testable import Cleanup
import Core
import Foundation
import Testing
import TestSupport

struct CleanupPlannerTests {
    private func plan(_ findings: [Finding], home: URL) async throws -> CleanupPlan {
        try await CleanupPlanner(files: ReadOnlyFS(), home: home).plan(findings)
    }

    @Test func measuresEveryPath() async throws {
        let home = try TemporaryDirectory()
        let first = try home.file("Library/Caches/one/a", bytes: 10_000).deletingLastPathComponent()
        let second = try home.file("Library/Caches/two/a", bytes: 10_000).deletingLastPathComponent()
        let plan = try await plan([.sample([first, second])], home: home.url)

        #expect(plan.items.map(\.url?.lastPathComponent) == ["one", "two"])
        #expect(plan.items.reduce(0) { $0 + $1.size } >= 20_000)
        #expect(plan.refusals.isEmpty)
    }

    @Test func refusesWhatIsNotAllowed() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one", bytes: 1)

        let findings: [Finding] = [
            .sample([file], .protected),
            .sample([file], removal: .unsupported),
            .sample([]),
            .sample([home.url.appending(path: "Library/Caches/gone")]),
        ]

        let plan = try await plan(findings, home: home.url)

        #expect(plan.items.isEmpty)
        #expect(plan.refusals.map(\.obstacle) == [.protected, .unsupported, .noPath, .missing])
    }

    @Test func findingIsNotRemovableByDefault() {
        let finding = Finding(id: "a", scanner: .disk, group: "a", title: "a", summary: "a")

        #expect(finding.removal == .unsupported)
    }

    @Test func keepsOnlyOutermostPaths() async throws {
        let home = try TemporaryDirectory()
        let inner = try home.file("Library/Caches/one/inner", bytes: 1)
        let outer = inner.deletingLastPathComponent()
        let plan = try await plan([.sample([inner]), .sample([outer]), .sample([outer])], home: home.url)

        #expect(plan.items.map(\.url?.lastPathComponent) == ["one"])
    }

    @Test func plansCommandOnce() async throws {
        let home = try TemporaryDirectory()
        let command = Finding.sample([], .review, removal: .command(.dockerImages))
        let plan = try await plan([command, command], home: home.url)

        #expect(plan.items.map(\.id) == ["docker image prune --all --force"])
        #expect(plan.refusals.isEmpty)
    }
}
