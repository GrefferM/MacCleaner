import Cleanup
import Foundation

struct HistoryRow: Identifiable {
    enum Content {
        case operation(CleanupOperation)
        case entry(CleanupEntry)
    }

    let id: UUID
    let content: Content

    var entry: CleanupEntry? {
        guard case let .entry(entry) = content else { return nil }

        return entry
    }

    var size: Int64 {
        switch content {
        case let .operation(operation): operation.size
        case let .entry(entry): entry.size
        }
    }
}
