import Cleanup
import Foundation

struct CleanupOperation: Identifiable {
    let id: UUID
    let entries: [CleanupEntry]

    var date: Date { entries.map(\.date).min() ?? .distantPast }

    var size: Int64 {
        entries.reduce(0) { sum, entry in
            if case .failed = entry.state { return sum }

            return sum + entry.size
        }
    }
}
