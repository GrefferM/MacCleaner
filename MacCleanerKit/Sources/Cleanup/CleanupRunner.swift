import Core
import Foundation

public actor CleanupRunner: Cleaning {
    private let files: any FileReading
    private let trash: any Trashing
    private let tools: any ToolRunning
    private let journal: CleanupJournal
    private let paths: PathGuard
    private let planner: CleanupPlanner

    public init(
        files: any FileReading,
        trash: any Trashing,
        tools: any ToolRunning,
        journal: CleanupJournal,
        home: URL = .homeDirectory
    ) {
        self.files = files
        self.trash = trash
        self.tools = tools
        self.journal = journal
        paths = PathGuard(files: files, home: home)
        planner = CleanupPlanner(files: files, home: home)
    }

    public func plan(_ findings: [Finding]) async throws -> CleanupPlan {
        try await planner.plan(findings)
    }

    public func run(_ plan: ConfirmedPlan, onChange: @Sendable (CleanupEntry) async -> Void) async throws {
        let operation = UUID()

        for item in plan.items {
            guard !Task.isCancelled else { break }

            let entry = CleanupEntry(item, operation: operation)

            try journal.save(entry)

            await onChange(entry)

            let finished = await clean(item, entry)

            try journal.save(finished)

            await onChange(finished)
        }
    }

    public func restore(_ id: CleanupEntry.ID) throws -> CleanupEntry {
        guard var entry = try journal.entries().first(where: { $0.id == id }),
            entry.state == .trashed,
            let trashed = entry.trashed,
            let original = entry.original
        else { throw CleanupObstacle.notInTrash }

        if let obstacle = paths.obstacle(at: original) { throw obstacle }

        guard isPresent(entry) else { throw CleanupObstacle.notInTrash }

        guard files.identity(of: original) == nil else { throw CleanupObstacle.occupied }

        do {
            try trash.restore(trashed, to: original)
        } catch {
            throw CleanupObstacle.system(error.localizedDescription)
        }

        entry.state = .restored(.now)
        entry.trashed = nil

        try journal.save(entry)

        return entry
    }

    public func entries() throws -> [CleanupEntry] {
        try journal.entries().map(reconciled)
    }

    public func present() throws -> Set<CleanupEntry.ID> {
        Set(try journal.entries().filter(isPresent).map(\.id))
    }

    private func reconciled(_ entry: CleanupEntry) -> CleanupEntry {
        guard entry.state == .trashed,
            !isPresent(entry),
            let original = entry.original,
            files.identity(of: original) == entry.identity
        else { return entry }

        var returned = entry

        returned.state = .restored(nil)

        return returned
    }

    private func isPresent(_ entry: CleanupEntry) -> Bool {
        guard entry.state == .trashed, let trashed = entry.trashed else { return false }

        return files.identity(of: trashed) == entry.identity
    }

    private func clean(_ item: CleanupItem, _ started: CleanupEntry) async -> CleanupEntry {
        var entry = started

        do {
            switch item.target {
            case let .file(url, identity):
                try check(url, identity)
                entry.trashed = try trash.trash(url)
                entry.state = .trashed
            case let .command(command):
                entry.size = try await complete(command) ?? item.size
                entry.state = .removed
            }
        } catch let obstacle as CleanupObstacle {
            entry.state = .failed(obstacle)
        } catch {
            entry.state = .failed(.system(error.localizedDescription))
        }

        return entry
    }

    private func complete(_ command: CleanupCommand) async throws -> Int64? {
        let tools = tools

        return try await Task { try await tools.run(command) }.value
    }

    private func check(_ url: URL, _ identity: FileIdentity) throws {
        if let obstacle = paths.obstacle(at: url) { throw obstacle }

        guard let current = files.identity(of: url) else { throw CleanupObstacle.missing }

        guard current == identity else { throw CleanupObstacle.changed }
    }
}
