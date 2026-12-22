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
        case .remoteTool: .cleanupObstacleRemote
        case .simulatorRunning: .cleanupObstacleSimulator
        case .runtimeRemains: .cleanupObstacleRuntime
        case .packageRemains: .cleanupObstaclePackage
        case .serviceRemains: .cleanupObstacleService
        case .appRemains: .cleanupObstacleApp
        case .toolMissing: .cleanupObstacleToolMissing
        case .toolTimedOut: .cleanupObstacleToolTimeout
        case let .tool(reason): .cleanupObstacleTool(reason: reason)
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
