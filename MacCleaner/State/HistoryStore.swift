import Cleanup
import Foundation
import Observation

@Observable
final class HistoryStore {
    private(set) var entries: [CleanupEntry] = []
    private(set) var present: Set<CleanupEntry.ID> = []
    private(set) var conflicts: [CleanupEntry.ID: CleanupObstacle] = [:]
    private(set) var failure: String?

    @ObservationIgnored private let cleaner: any Cleaning

    init(cleaner: any Cleaning) {
        self.cleaner = cleaner
    }

    var restorable: [CleanupEntry] { entries.filter { present.contains($0.id) } }

    var operations: [CleanupOperation] {
        Dictionary(grouping: entries, by: \.operation)
            .map { CleanupOperation(id: $0.key, entries: $0.value) }
            .sorted { $0.date > $1.date }
    }

    func refresh() async {
        do {
            entries = try await cleaner.entries()
            present = try await cleaner.present()
            failure = nil
        } catch {
            failure = error.localizedDescription
        }
    }

    func restore(_ chosen: [CleanupEntry]) async {
        for entry in chosen where present.contains(entry.id) {
            do {
                _ = try await cleaner.restore(entry.id)
                conflicts[entry.id] = nil
            } catch let obstacle as CleanupObstacle {
                conflicts[entry.id] = obstacle
            } catch {
                conflicts[entry.id] = .system(error.localizedDescription)
            }
        }

        await refresh()
    }
}
