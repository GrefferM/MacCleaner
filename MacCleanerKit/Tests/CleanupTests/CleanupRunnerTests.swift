import Cleanup
import Core
import Foundation
import Testing

struct CleanupRunnerTests {
    private let files = ReadOnlyFS()

    private func journal(_ home: URL) -> CleanupJournal {
        CleanupJournal(file: home.appending(path: "journal/cleanup.json"))
    }

    private func runner(_ home: URL) -> CleanupRunner {
        let trash = FolderTrash(folder: home.appending(path: "trash"))

        return CleanupRunner(files: files, trash: trash, journal: journal(home), home: home)
    }

    private func plan(_ url: URL, home: URL) async throws -> ConfirmedPlan {
        try await CleanupPlanner(files: files, home: home).plan([.sample([url])]).confirmed()
    }

    @Test func movesToTrashAndRestores() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one/a", bytes: 100)
        let folder = file.deletingLastPathComponent()
        let runner = runner(home.url)
        let entry = try #require(try await runner.run(plan(folder, home: home.url)).first)

        #expect(entry.state == .trashed)
        #expect(!files.exists(folder))
        #expect(try journal(home.url).entries() == [entry])

        let restored = try await runner.restore(entry.id)

        #expect(restored.state == .restored)
        #expect(try files.data(at: file).count == 100)
        #expect(try journal(home.url).entries() == [restored])

        await #expect(throws: CleanupObstacle.notInTrash) { try await runner.restore(entry.id) }
    }

    @Test func leavesReplacedFileAlone() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one", bytes: 1)
        let plan = try await plan(file, home: home.url)

        try FileManager.default.moveItem(at: file, to: home.url.appending(path: "moved"))
        try home.file("Library/Caches/one", bytes: 2)

        let entries = try await runner(home.url).run(plan)

        #expect(entries.map(\.state) == [.failed(.changed)])
        #expect(files.exists(file))
    }

    @Test func reportsMissingFile() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one", bytes: 1)
        let plan = try await plan(file, home: home.url)

        try FileManager.default.moveItem(at: file, to: home.url.appending(path: "moved"))

        #expect(try await runner(home.url).run(plan).map(\.state) == [.failed(.missing)])
    }

    @Test func doesNotOverwriteOnRestore() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one", bytes: 1)
        let runner = runner(home.url)
        let entry = try #require(try await runner.run(plan(file, home: home.url)).first)

        try home.file("Library/Caches/one", bytes: 2)

        await #expect(throws: CleanupObstacle.occupied) { try await runner.restore(entry.id) }
        #expect(try files.data(at: file).count == 2)
    }

    @Test func doesNothingWithoutJournal() async throws {
        let home = try TemporaryDirectory()
        let file = try home.file("Library/Caches/one", bytes: 1)

        try home.file("journal/cleanup.json", bytes: 3)

        let plan = try await plan(file, home: home.url)

        await #expect(throws: (any Error).self) { try await runner(home.url).run(plan) }
        #expect(files.exists(file))
    }

    @Test func movesLinkWithoutItsTarget() async throws {
        let home = try TemporaryDirectory()
        let target = try home.file("Projects/real", bytes: 1)
        let link = try home.link("Projects/alias", to: target)
        let entries = try await runner(home.url).run(plan(link, home: home.url))

        #expect(entries.map(\.state) == [.trashed])
        #expect(files.identity(of: link) == nil)
        #expect(files.exists(target))
    }
}
