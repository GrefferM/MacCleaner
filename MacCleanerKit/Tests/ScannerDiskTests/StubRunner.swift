import Core
import Foundation

struct StubRunner: ProcessRunning {
    let result: Result<Data, CommandError>

    func run(_ command: AllowedCommand) async throws -> CommandOutput {
        CommandOutput(status: 0, stdout: try result.get(), stderr: Data())
    }
}
