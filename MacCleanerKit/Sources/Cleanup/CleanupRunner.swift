import Core
import Foundation

public actor CleanupRunner {
    private let files: any FileReading
    private let trash: any Trashing
    private let journal: CleanupJournal
    private let paths: PathGuard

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
    }

    public func run(_ plan: ConfirmedPlan) throws -> [CleanupEntry] {
        var entries: [CleanupEntry] = []

        for item in plan.items {
            guard !Task.isCancelled else { break }

            entries.append(try clean(item))
        }

        return entries
    }

    public func restore(_ id: CleanupEntry.ID) throws -> CleanupEntry {
        guard var entry = try journal.entries().first(where: { $0.id == id }),
            entry.state == .trashed,
            let trashed = entry.trashed
        else { throw CleanupObstacle.notInTrash }

        if let obstacle = paths.obstacle(at: entry.original) { throw obstacle }

        guard let identity = files.identity(of: trashed) else { throw CleanupObstacle.notInTrash }

        guard identity == entry.identity else { throw CleanupObstacle.changed }

        guard files.identity(of: entry.original) == nil else { throw CleanupObstacle.occupied }

        try trash.restore(trashed, to: entry.original)

        entry.state = .restored
        entry.trashed = nil

        try journal.save(entry)

        return entry
    }

    private func clean(_ item: CleanupItem) throws -> CleanupEntry {
        var entry = CleanupEntry(item)

        try journal.save(entry)

        if let obstacle = obstacle(for: item) {
            entry.state = .failed(obstacle)
        } else {
            do {
                entry.trashed = try trash.trash(item.url)
                entry.state = .trashed
            } catch {
                entry.state = .failed(.system(error.localizedDescription))
            }
        }

        try journal.save(entry)

        return entry
    }

    private func obstacle(for item: CleanupItem) -> CleanupObstacle? {
        if let obstacle = paths.obstacle(at: item.url) { return obstacle }

        guard let identity = files.identity(of: item.url) else { return .missing }

        return identity == item.identity ? nil : .changed
    }
}
