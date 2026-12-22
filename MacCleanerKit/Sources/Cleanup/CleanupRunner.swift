import Core
import Foundation

public actor CleanupRunner: Cleaning {
    private let files: any FileReading
    private let trash: any Trashing
    private let journal: CleanupJournal
    private let paths: PathGuard
    private let planner: CleanupPlanner

    public init(
        files: any FileReading,
        trash: any Trashing,
        journal: CleanupJournal,
        home: URL = .homeDirectory
    ) {
        self.files = files
        self.trash = trash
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

            let finished = clean(item, entry)

            try journal.save(finished)

            await onChange(finished)
        }
    }

    public func restore(_ id: CleanupEntry.ID) throws -> CleanupEntry {
        guard var entry = try journal.entries().first(where: { $0.id == id }),
            entry.state == .trashed,
            let trashed = entry.trashed
        else { throw CleanupObstacle.notInTrash }

        if let obstacle = paths.obstacle(at: entry.original) { throw obstacle }

        guard isPresent(entry) else { throw CleanupObstacle.notInTrash }

        guard files.identity(of: entry.original) == nil else { throw CleanupObstacle.occupied }

        do {
            try trash.restore(trashed, to: entry.original)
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
        guard entry.state == .trashed, !isPresent(entry), files.identity(of: entry.original) == entry.identity else {
            return entry
        }

        var returned = entry

        returned.state = .restored(nil)

        return returned
    }

    private func isPresent(_ entry: CleanupEntry) -> Bool {
        guard entry.state == .trashed, let trashed = entry.trashed else { return false }

        return files.identity(of: trashed) == entry.identity
    }

    private func clean(_ item: CleanupItem, _ started: CleanupEntry) -> CleanupEntry {
        var entry = started

        if let obstacle = obstacle(for: item) {
            entry.state = .failed(obstacle)

            return entry
        }

        do {
            entry.trashed = try trash.trash(item.url)
            entry.state = .trashed
        } catch {
            entry.state = .failed(.system(error.localizedDescription))
        }

        return entry
    }

    private func obstacle(for item: CleanupItem) -> CleanupObstacle? {
        if let obstacle = paths.obstacle(at: item.url) { return obstacle }

        guard let identity = files.identity(of: item.url) else { return .missing }

        return identity == item.identity ? nil : .changed
    }
}
