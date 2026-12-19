import Core
import Foundation

struct StubRunner: ProcessRunning {
    var result: Result<Data, CommandError> = .failure(.notInstalled)
    var outputs: [AllowedCommand: String] = [:]

    func run(_ command: AllowedCommand) async throws -> CommandOutput {
        let stdout = try outputs[command].map { Data($0.utf8) } ?? result.get()

        return CommandOutput(status: 0, stdout: stdout, stderr: Data())
    }
}
