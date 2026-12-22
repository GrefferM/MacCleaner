import Cleanup
import Foundation

extension CleanupObstacle {
    var text: LocalizedStringResource {
        switch self {
        case .unsupported, .noPath: .cleanupObstacleUnsupported
        case .protected: .cleanupObstacleProtected
        case .outsideHome: .cleanupObstacleOutside
        case .sharedFolder: .cleanupObstacleShared
        case .behindLink: .cleanupObstacleLink
        case .missing: .cleanupObstacleMissing
        case .changed: .cleanupObstacleChangedRun
        case .occupied: .cleanupObstacleOccupied
        case .notInTrash: .cleanupObstacleGone
        case let .system(reason): .cleanupObstacleSystem(reason: reason)
        }
    }

    func restoreText(_ name: String) -> LocalizedStringResource {
        switch self {
        case .occupied: .historyConflictOccupied(name: name)
        case .notInTrash: .cleanupObstacleGone
        default: .historyConflictOther(reason: String(localized: text))
        }
    }
}
