import Core
import Foundation

struct CleanupSection: Identifiable {
    enum Kind: Hashable {
        case level(Safety)
        case refused
        case failed
        case trashed
        case restored
        case untouched
    }

    let kind: Kind
    let rows: [CleanupRow]
    var count: String?
    var size: Int64?

    var id: Kind { kind }

    var title: LocalizedStringResource {
        switch kind {
        case let .level(level): level.title
        case .refused: .cleanupSectionRefused
        case .failed: .historyStateFailed
        case .trashed: .historyStateTrashed
        case .restored: .historyStateRestored
        case .untouched: .cleanupSectionUntouched
        }
    }

    var note: LocalizedStringResource? {
        switch kind {
        case .level(.review): .cleanupNoteReview
        case .level(.risky): .cleanupNoteRisky
        default: nil
        }
    }
}
