@testable import Cleanup
import Core
import Foundation
import Testing
import TestSupport

struct CleanupRunnerTests {
    private let files = ReadOnlyFS()

    private func journal(_ home: URL) -> CleanupJournal {
        CleanupJournal(file: home.appending(path: "journal/cleanup.json"))
    }

    private func runner(
        _ home: URL,
        tools: StubTools = StubTools(),
        services: StubServices = StubServices()
    ) -> CleanupRunner {
        let trash = FolderTrash(folder: home.appending(path: "trash"))

        return CleanupRunner(
            files: files,
            trash: trash,
            tools: tools,
            services: services,
            journal: journal(home),
            home: home
        )
    }

    private func plan(_ url: URL, home: URL) async throws -> ConfirmedPlan {
        let plan = try await CleanupPlanner(files: files, home: home).plan([.sample([url])])

        return plan.confirmed(Set(plan.items.map(\.id)))
    }

    private func run(_ plan: ConfirmedPlan, with runner: CleanupRunner) async throws -> [CleanupEntry] {
        try await runner.run(plan) { _ in }

        return try await runner.entries()
    }

    @Test func movesToTrashAndRestores() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one/a", bytes: 100)
        let folder = file.deletingLastPathComponent()
        let runner = runner(home.url)
        let entry = try #require(try await run(plan(folder, home: home.url), with: runner).first)

        #expect(entry.state == .trashed)
        #expect(!files.exists(folder))
        #expect(try await runner.present() == [entry.id])

        let restored = try await runner.restore(entry.id)

        guard case .restored = restored.state else { throw CleanupObstacle.notInTrash }

        #expect(try files.data(at: file).count == 100)
        #expect(try await runner.entries() == [restored])
        #expect(try await runner.present().isEmpty)

        await #expect(throws: CleanupObstacle.notInTrash) { try await runner.restore(entry.id) }
    }

    @Test func leavesReplacedFileAlone() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one", bytes: 1)
        let plan = try await plan(file, home: home.url)

        try FileManager.default.moveItem(at: file, to: home.url.appending(path: "moved"))
        try home.file("Library/Caches/one", bytes: 2)

        let entries = try await run(plan, with: runner(home.url))

        #expect(entries.map(\.state) == [.failed(.changed)])
        #expect(files.exists(file))
    }

    @Test func reportsMissingFile() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one", bytes: 1)
        let plan = try await plan(file, home: home.url)

        try FileManager.default.moveItem(at: file, to: home.url.appending(path: "moved"))

        #expect(try await run(plan, with: runner(home.url)).map(\.state) == [.failed(.missing)])
    }

    @Test func doesNotOverwriteOnRestore() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one", bytes: 1)
        let runner = runner(home.url)
        let entry = try #require(try await run(plan(file, home: home.url), with: runner).first)

        try home.file("Library/Caches/one", bytes: 2)

        await #expect(throws: CleanupObstacle.occupied) { try await runner.restore(entry.id) }
        #expect(try files.data(at: file).count == 2)
    }

    @Test func doesNothingWithoutJournal() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one", bytes: 1)

        try home.file("journal/cleanup.json", bytes: 3)

        let plan = try await plan(file, home: home.url)

        await #expect(throws: (any Error).self) { try await run(plan, with: runner(home.url)) }
        #expect(files.exists(file))
    }

    @Test func movesLinkWithoutItsTarget() async throws {
        let home = try TemporaryDirectory()
        let target = try home.file("Projects/real", bytes: 1)
        let link = try home.link("Projects/alias", to: target)
        let entries = try await run(plan(link, home: home.url), with: runner(home.url))

        #expect(entries.map(\.state) == [.trashed])
        #expect(files.identity(of: link) == nil)
        #expect(files.exists(target))
    }

    @Test func runsOnlyConfirmedItems() async throws {
        let home = try TemporaryDirectory()
        let first = try home.file("Library/Caches/one", bytes: 1)
        let second = try home.file("Library/Caches/two", bytes: 1)
        let plan = try await CleanupPlanner(files: files, home: home.url).plan([.sample([first]), .sample([second])])
        let chosen = plan.items.filter { $0.url?.lastPathComponent == "one" }.map(\.id)

        _ = try await run(plan.confirmed(Set(chosen)), with: runner(home.url))

        #expect(!files.exists(first))
        #expect(files.exists(second))
    }

    @Test func noticesRestoreOutsideApp() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one", bytes: 1)
        let runner = runner(home.url)
        let entry = try #require(try await run(plan(file, home: home.url), with: runner).first)

        try FileManager.default.moveItem(at: #require(entry.trashed), to: file)

        #expect(try await runner.present().isEmpty)
        #expect(try await runner.entries().map(\.state) == [.restored(nil)])
    }

    @Test func noticesEmptiedTrash() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one", bytes: 1)
        let runner = runner(home.url)
        let entry = try #require(try await run(plan(file, home: home.url), with: runner).first)

        try FileManager.default.removeItem(at: #require(entry.trashed))

        #expect(try await runner.present().isEmpty)
        await #expect(throws: CleanupObstacle.notInTrash) { try await runner.restore(entry.id) }
    }

    private func commandPlan(_ home: URL) async throws -> ConfirmedPlan {
        let finding = Finding.sample([], removal: .command(.dockerBuildCache))
        let plan = try await CleanupPlanner(files: files, home: home).plan([finding])

        return plan.confirmed(Set(plan.items.map(\.id)))
    }

    @Test func commandCannotBeRestored() async throws {
        let home = try TemporaryDirectory()
        let runner = runner(home.url, tools: StubTools(result: .success(2_000)))
        let entry = try #require(try await run(commandPlan(home.url), with: runner).first)

        #expect(entry.state == .removed)
        #expect(entry.size == 2_000)
        #expect(entry.command == "docker builder prune --all --force")
        #expect(try await runner.present().isEmpty)
        await #expect(throws: CleanupObstacle.notInTrash) { try await runner.restore(entry.id) }
    }

    @Test func failedCommandIsReported() async throws {
        let home = try TemporaryDirectory()
        let runner = runner(home.url, tools: StubTools(result: .failure(.remoteTool)))

        #expect(try await run(commandPlan(home.url), with: runner).map(\.state) == [.failed(.remoteTool)])
    }

    private func agent() throws -> (finding: Finding, service: LaunchService) {
        let plist = URL(filePath: "/Library/LaunchAgents/a.plist")
        let service = try #require(LaunchService(label: "com.vendor.agent", plist: plist, domain: .user))

        let finding = Finding(
            id: "agent",
            scanner: .background,
            group: "a",
            title: "a",
            summary: "a",
            service: .agent(service)
        )

        return (finding, service)
    }

    @Test func disabledAgentCanBeEnabledFromHistory() async throws {
        let home = try TemporaryDirectory()
        let services = StubServices()
        let runner = runner(home.url, services: services)
        let entry = try await runner.disable(agent().finding)

        #expect(entry.state == .disabled)
        #expect(try await runner.present() == [entry.id])

        guard case .restored = try await runner.restore(entry.id).state else { throw CleanupObstacle.notInTrash }

        #expect(try await services.disabledLabels().isEmpty)
        #expect(try await runner.present().isEmpty)
    }

    @Test func noticesAgentEnabledOutsideApp() async throws {
        let home = try TemporaryDirectory()
        let services = StubServices()
        let runner = runner(home.url, services: services)
        let agent = try agent()

        _ = try await runner.disable(agent.finding)
        try await services.enable(agent.service)

        #expect(try await runner.entries().map(\.state) == [.restored(nil)])
    }

    @Test func failedSwitchIsRecorded() async throws {
        let home = try TemporaryDirectory()
        let runner = runner(home.url, services: StubServices(failure: .serviceRemains))

        #expect(try await runner.disable(agent().finding).state == .failed(.serviceRemains))
        #expect(try await runner.entries().count == 1)
    }

    private func app(_ home: borrowing TemporaryDirectory) throws -> Finding {
        let app = try home.file("Applications/Tool.app/Contents/a", bytes: 1)
        let data = try home.file("Library/Caches/com.vendor.tool/a", bytes: 1).deletingLastPathComponent()

        return Finding(
            id: "app",
            scanner: .installed,
            group: "a",
            title: "Tool",
            summary: "a",
            paths: [app.deletingLastPathComponent().deletingLastPathComponent()],
            removal: .trash,
            attachments: [AttachedItem(url: data, place: "Caches", size: 1, safety: .safe, reason: "")],
            proposal: SafetyProposal(.review, because: "a")
        )
    }

    @Test func appGoesWithItsData() async throws {
        let home = try TemporaryDirectory()
        let plan = try await CleanupPlanner(files: files, home: home.url).plan([app(home)])
        let entries = try await run(plan.confirmed(Set(plan.items.map(\.id))), with: runner(home.url))

        #expect(entries.map(\.title) == ["Tool", "Tool · Caches"])
        #expect(entries.map(\.state) == [.trashed, .trashed])
        #expect(plan.items.map(\.safety) == [.review, .safe])
    }

    @Test func dataStaysWhenAppDoes() async throws {
        let home = try TemporaryDirectory()
        let finding = try app(home)
        let plan = try await CleanupPlanner(files: files, home: home.url).plan([finding])

        try FileManager.default.moveItem(at: #require(finding.paths.first), to: home.url.appending(path: "moved"))

        let entries = try await run(plan.confirmed(Set(plan.items.map(\.id))), with: runner(home.url))

        #expect(entries.map(\.state) == [.failed(.missing), .failed(.appRemains)])
        #expect(files.exists(home.url.appending(path: "Library/Caches/com.vendor.tool/a")))
    }

    @Test func shortcutsGoAfterTheirApp() async throws {
        let home = try TemporaryDirectory()
        let part = try home.file("Applications/Kit/Kit.app/Contents/Part.app/Contents/a", bytes: 1)
            .deletingLastPathComponent().deletingLastPathComponent()
        let folder = home.url.appending(path: "Applications/Kit")

        try home.link("Applications/Kit/Part.app", to: part)

        let found = try files.contents(of: folder)
        let app = try #require(found.first { $0.lastPathComponent == "Kit.app" })
        let link = try #require(found.first { $0.lastPathComponent == "Part.app" })

        let finding = Finding(
            id: "app",
            scanner: .installed,
            group: "a",
            title: "Kit",
            summary: "a",
            paths: [app],
            removal: .trash,
            attachments: [
                AttachedItem(url: link, place: "Link", size: 0, safety: .safe, reason: ""),
                AttachedItem(url: folder, place: "Folder", size: 0, safety: .safe, reason: ""),
            ],
            proposal: SafetyProposal(.review, because: "a")
        )

        let runner = runner(home.url)
        let plan = try await CleanupPlanner(files: files, home: home.url).plan([finding])
        let entries = try await run(plan.confirmed(Set(plan.items.map(\.id))), with: runner)

        #expect(entries.map(\.state) == [.trashed, .trashed, .trashed])
        #expect(plan.items.last?.size == 0)
        #expect(!files.exists(folder))

        for entry in entries.dropLast() {
            _ = try await runner.restore(entry.id)
        }

        #expect(files.linkDestination(link)?.lastPathComponent == "Part.app")
        #expect(files.exists(part))
    }
}
