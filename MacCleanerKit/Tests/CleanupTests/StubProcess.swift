import Core
import Foundation

struct StubProcess: ProcessRunning, CommandLaunching {
    var endpoint = "unix:///Users/test/.docker/run/docker.sock\n"
    var devices = ""
    var runtimes = ""
    var result: Result<String, CommandError> = .success("")

    func run(_ command: AllowedCommand) async throws -> CommandOutput {
        switch command {
        case .simulators: output(devices)
        case .simulatorRuntimes: output(runtimes)
        default: output(endpoint)
        }
    }

    func launch(_ executables: [String], _ arguments: [String], timeout: Duration) async throws -> CommandOutput {
        output(try result.get())
    }

    private func output(_ text: String) -> CommandOutput {
        CommandOutput(status: 0, stdout: Data(text.utf8), stderr: Data())
    }
}
