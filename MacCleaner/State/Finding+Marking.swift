import Core
import Foundation

extension Finding {
    var markObstacle: LocalizedStringResource? {
        guard safety != .protected else { return .cleanupObstacleProtected }

        return switch removal {
        case .trash: paths.isEmpty ? .cleanupObstacleUnsupported : nil
        case .parts: .cleanupObstacleParts
        case .command: nil
        case let .tool(name): .cleanupObstacleCommand(tool: name)
        case let .blocked(reason): "\(reason)"
        case .unsupported: .cleanupObstacleUnsupported
        }
    }

    var command: CleanupCommand? {
        guard case let .command(command) = removal else { return nil }

        return command
    }

    var removableBytes: Int64 { (command == nil ? size : reclaimable) ?? 0 }
    var isSafeToMark: Bool { safety == .safe && command == nil && markObstacle == nil }
}
