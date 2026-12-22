import Core
import Foundation

extension Finding {
    var markObstacle: LocalizedStringResource? {
        guard safety != .protected else { return .cleanupObstacleProtected }

        return switch removal {
        case .trash: paths.isEmpty ? .cleanupObstacleUnsupported : nil
        case .parts: .cleanupObstacleParts
        case .command: nil
        case let .blocked(reason): "\(reason)"
        case .unsupported: .cleanupObstacleUnsupported
        }
    }

    var isSafeToMark: Bool { safety == .safe && command == nil && markObstacle == nil }
}
