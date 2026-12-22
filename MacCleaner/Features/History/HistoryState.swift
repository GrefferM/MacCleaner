import Cleanup
import SwiftUI

enum HistoryState {
    case trashed
    case gone
    case removed
    case disabled
    case restored(Date?)
    case failed(String)

    init(_ entry: CleanupEntry, isPresent: Bool) {
        self = switch entry.state {
        case .started: .failed(String(localized: .historyReasonStarted))
        case .trashed: isPresent ? .trashed : .gone
        case .removed: .removed
        case .disabled: .disabled
        case let .restored(date): .restored(date)
        case let .failed(obstacle): .failed(String(localized: obstacle.text))
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .trashed: .historyStateTrashed
        case .gone: .historyStateGone
        case .removed: .historyStateRemoved
        case .disabled: .historyStateDisabled
        case .restored: .historyStateRestored
        case .failed: .historyStateFailed
        }
    }

    var help: String {
        switch self {
        case .trashed: ""
        case .disabled: String(localized: .historyDisabledHelp)
        case .removed: String(localized: .historyRemovedHelp)
        case .gone: String(localized: .cleanupObstacleGone)
        case .restored(nil): String(localized: .historyRestoredOutside)
        case let .restored(date?):
            String(localized: .historyRestoredAt(date: date.formatted(date: .abbreviated, time: .shortened)))
        case let .failed(reason): reason
        }
    }

    var reason: String? {
        guard case let .failed(reason) = self else { return nil }

        return reason
    }

    var isGone: Bool {
        guard case .gone = self else { return false }

        return true
    }

    var tint: Color {
        switch self {
        case .trashed, .removed, .disabled: .textSecondary
        case .gone: .textTertiary
        case .restored: .safetySafe
        case .failed: .safetyRisky
        }
    }

    var fill: Color {
        switch self {
        case .trashed, .removed, .disabled: .bgSunken
        case .gone: .clear
        case .restored: .safetySafeFill
        case .failed: .safetyRiskyFill
        }
    }
}
