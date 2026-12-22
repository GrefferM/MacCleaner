import Core
import Foundation

public actor CleanupRunner: Cleaning {
    private let files: any FileReading
    private let trash: any Trashing
    private let tools: any ToolRunning
    private let services: any ServiceSwitching
    private let journal: CleanupJournal
    private let paths: PathGuard
    private let planner: CleanupPlanner

    public init(
        files: any FileReading,
        trash: any Trashing,
        tools: any ToolRunning,
        services: any ServiceSwitching,
        journal: CleanupJournal,
        home: URL = .homeDirectory
    ) {
        self.files = files
        self.trash = trash
        self.tools = tools
        self.services = services
        self.journal = journal
        paths = PathGuard(files: files, home: home)
        planner = CleanupPlanner(files: files, home: home)
    }

    public func plan(_ findings: [Finding]) async throws -> CleanupPlan {
        try await planner.plan(findings)
    }

    public func run(_ plan: ConfirmedPlan, onChange: @Sendable (CleanupEntry) async -> Void) async throws {
        let operation = UUID()
        var failed: Set<CleanupItem.ID> = []

        for item in plan.items {
            guard !Task.isCancelled else { break }

            let entry = CleanupEntry(item, operation: operation)

            try journal.save(entry)

            await onChange(entry)

            let isOrphan = item.requires.map(failed.contains) == true
            let finished = isOrphan ? entry.failed(.appRemains) : await clean(item, entry)

            if case .failed = finished.state {
                failed.insert(item.id)
            }

            try journal.save(finished)

            await onChange(finished)
        }
    }

    public func disable(_ finding: Finding) async throws -> CleanupEntry {
        guard case let .agent(service) = finding.service else { throw CleanupObstacle.unsupported }

        var entry = CleanupEntry(finding, service: service)
        let services = services

        try journal.save(entry)

        do {
            try await Task { try await services.disable(service) }.value
            entry.state = .disabled
        } catch {
            entry.state = .failed(error as? CleanupObstacle ?? .system(error.localizedDescription))
        }

        try journal.save(entry)

        return entry
    }

    public func enable(_ service: LaunchService) async throws {
        let services = services

        try await Task { try await services.enable(service) }.value

        for var entry in try journal.entries() where entry.service == service.label && entry.state == .disabled {
            entry.state = .restored(.now)

            try journal.save(entry)
        }
    }

    public func restore(_ id: CleanupEntry.ID) async throws -> CleanupEntry {
        if let entry = try journal.entries().first(where: { $0.id == id }), entry.state == .disabled {
            return try await enable(entry)
        }

        return try restoreFile(id)
    }

    private func enable(_ entry: CleanupEntry) async throws -> CleanupEntry {
        guard let label = entry.service,
            let plist = entry.original,
            let service = LaunchService(label: label, plist: plist, domain: .user)
        else { throw CleanupObstacle.unsupported }

        try await enable(service)

        return try journal.entries().first { $0.id == entry.id } ?? entry
    }

    private func restoreFile(_ id: CleanupEntry.ID) throws -> CleanupEntry {
        guard var entry = try journal.entries().first(where: { $0.id == id }),
            entry.state == .trashed,
            let trashed = entry.trashed,
            let original = entry.original
        else { throw CleanupObstacle.notInTrash }

        if let obstacle = paths.obstacle(at: original) { throw obstacle }

        guard CleanupPresence(files: files).isPresent(entry) else { throw CleanupObstacle.notInTrash }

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

    public func entries() async throws -> [CleanupEntry] {
        let entries = try journal.entries()

        return entries.map(try await presence(of: entries).reconciled)
    }

    public func present() async throws -> Set<CleanupEntry.ID> {
        let entries = try journal.entries()

        return Set(entries.filter(try await presence(of: entries).isPresent).map(\.id))
    }

    private func presence(of entries: [CleanupEntry]) async throws -> CleanupPresence {
        let hasDisabled = entries.contains { $0.state == .disabled }

        return CleanupPresence(files: files, disabled: hasDisabled ? try await services.disabledLabels() : [])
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
