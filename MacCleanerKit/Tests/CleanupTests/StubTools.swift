import Cleanup
import Core

struct StubTools: ToolRunning {
    var result: Result<Int64?, CleanupObstacle> = .success(nil)

    func run(_ command: CleanupCommand) async throws -> Int64? { try result.get() }
}
