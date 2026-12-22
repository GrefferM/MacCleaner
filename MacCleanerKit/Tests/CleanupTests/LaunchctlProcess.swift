import Core
import Foundation
import Synchronization

final class LaunchctlProcess: ProcessRunning, CommandLaunching {
    private struct State {
        var isLoaded: Bool
        var isDisabled: Bool
    }

    private let label: String
    private let isStubborn: Bool
    private let state: Mutex<State>

    init(label: String, isLoaded: Bool = true, isDisabled: Bool = false, isStubborn: Bool = false) {
        self.label = label
        self.isStubborn = isStubborn
        state = Mutex(State(isLoaded: isLoaded, isDisabled: isDisabled))
    }

    func run(_ command: AllowedCommand) async throws -> CommandOutput {
        let state = state.withLock(\.self)

        let text = command == .launchctlList
            ? "PID\tStatus\tLabel\n" + (state.isLoaded ? "10\t0\t\(label)\n" : "")
            : "\t\t\"\(label)\" => \(state.isDisabled ? "disabled" : "enabled")\n"

        return CommandOutput(status: 0, stdout: Data(text.utf8), stderr: Data())
    }

    func launch(_ executables: [String], _ arguments: [String], timeout: Duration) async throws -> CommandOutput {
        let wasLoaded = state.withLock { state in
            let wasLoaded = state.isLoaded

            switch arguments[0] {
            case "disable": state.isDisabled = true
            case "enable": state.isDisabled = false
            case "bootout": state.isLoaded = isStubborn
            case "bootstrap": state.isLoaded = true
            default: break
            }

            return wasLoaded
        }

        if arguments[0] == "bootout", !wasLoaded || isStubborn {
            throw CommandError.failed(status: 3, message: "Boot-out failed\n")
        }

        return CommandOutput(status: 0, stdout: Data(), stderr: Data())
    }
}
