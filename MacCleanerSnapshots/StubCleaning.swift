import Cleanup
import Core
import Foundation

struct StubCleaning: Cleaning {
    var sample: CleanupPlan = CleanupPlan(items: [], refusals: [])
    var failing: [String: CleanupObstacle] = [:]
    var pausesAfter: Int?
    var history: [CleanupEntry] = []
    var returned: CleanupEntry?
    var gone: Set<String> = []

    func plan(_ findings: [Finding]) async throws -> CleanupPlan { sample }

    func run(_ plan: ConfirmedPlan, onChange: @concurrent @Sendable (CleanupEntry) async -> Void) async throws {
        let operation = UUID()

        for (index, item) in plan.items.enumerated() {
            var entry = CleanupEntry(item, operation: operation)

            await onChange(entry)

            if index == pausesAfter {
                try await Task.sleep(for: .seconds(60))
            }

            entry.state = failing[item.title].map { .failed($0) } ?? (item.command == nil ? .trashed : .removed)

            await onChange(entry)
        }
    }

    func disable(_ finding: Finding) async throws -> CleanupEntry { throw CleanupObstacle.serviceRemains }

    func enable(_ service: LaunchService) async throws { throw CleanupObstacle.serviceRemains }

    func restore(_ id: CleanupEntry.ID) async throws -> CleanupEntry {
        guard let returned else { throw CleanupObstacle.occupied }

        return returned
    }

    func entries() async throws -> [CleanupEntry] { history }

    func present() async throws -> Set<CleanupEntry.ID> {
        Set(history.filter { $0.state == .trashed && !gone.contains($0.title) }.map(\.id))
    }
}
