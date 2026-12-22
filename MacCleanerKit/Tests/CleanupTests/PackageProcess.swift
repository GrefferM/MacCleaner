import Core
import Foundation

struct PackageProcess: ProcessRunning, CommandLaunching {
    var removed: URL?

    func run(_ command: AllowedCommand) async throws -> CommandOutput { output }

    func launch(_ executables: [String], _ arguments: [String], timeout: Duration) async throws -> CommandOutput {
        if let removed {
            try FileManager.default.removeItem(at: removed)
        }

        return output
    }

    private var output: CommandOutput { CommandOutput(status: 0, stdout: Data(), stderr: Data()) }
}
