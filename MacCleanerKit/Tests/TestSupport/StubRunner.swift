import Core
import Foundation

public struct StubRunner: ProcessRunning {
    private let result: Result<Data, CommandError>
    private let outputs: [AllowedCommand: String]

    public init(
        result: Result<Data, CommandError> = .failure(.notInstalled),
        outputs: [AllowedCommand: String] = [:]
    ) {
        self.result = result
        self.outputs = outputs
    }

    public func run(_ command: AllowedCommand) async throws -> CommandOutput {
        let stdout = try outputs[command].map { Data($0.utf8) } ?? result.get()

        return CommandOutput(status: 0, stdout: stdout, stderr: Data())
    }
}
