import Foundation

public struct ProcessRunner: ProcessRunning, CommandLaunching {
    private let files: any FileReading
    private let timeout: Duration

    public init(files: any FileReading, timeout: Duration = .seconds(30)) {
        self.files = files
        self.timeout = timeout
    }

    @concurrent
    public func run(_ command: AllowedCommand) async throws -> CommandOutput {
        try await launch(command.executables, command.arguments, timeout: timeout)
    }

    @concurrent
    package func launch(
        _ executables: [String],
        _ arguments: [String],
        timeout: Duration
    ) async throws -> CommandOutput {
        let candidates = executables.map { URL(filePath: $0) }

        guard let executable = candidates.first(where: files.exists) else {
            throw CommandError.notInstalled
        }

        let output = try await withThrowingTaskGroup(of: CommandOutput.self) { group in
            group.addTask { try await Self.execute(executable, arguments: arguments) }

            group.addTask {
                try await Task.sleep(for: timeout)

                throw CommandError.timedOut
            }

            defer { group.cancelAll() }

            guard let first = try await group.next() else { throw CommandError.timedOut }

            return first
        }

        guard output.status == 0 else {
            let message = String(bytes: output.stderr, encoding: .utf8) ?? ""

            throw CommandError.failed(status: output.status, message: message)
        }

        return output
    }

    @concurrent
    private static func execute(_ executable: URL, arguments: [String]) async throws -> CommandOutput {
        let process = Process()
        let gate = LaunchGate()
        let stdout = Pipe()
        let stderr = Pipe()

        process.executableURL = executable
        process.arguments = arguments
        process.environment = environment(for: executable)
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = stdout
        process.standardError = stderr

        return try await withTaskCancellationHandler {
            async let out = drain(stdout)
            async let err = drain(stderr)

            let status: Int32 = try await withCheckedThrowingContinuation { continuation in
                process.terminationHandler = { continuation.resume(returning: $0.terminationStatus) }

                do {
                    try gate.launch(process)
                } catch {
                    process.terminationHandler = nil
                    try? stdout.fileHandleForWriting.close()
                    try? stderr.fileHandleForWriting.close()
                    continuation.resume(throwing: error)
                }
            }

            return await CommandOutput(status: status, stdout: out, stderr: err)
        } onCancel: {
            gate.cancel(process)
        }
    }

    @concurrent
    private static func drain(_ pipe: Pipe) async -> Data {
        (try? pipe.fileHandleForReading.readToEnd()) ?? Data()
    }

    private static func environment(for executable: URL) -> [String: String] {
        let folder = executable.deletingLastPathComponent().path(percentEncoded: false)

        return [
            "PATH": "\(folder):/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin",
            "HOME": URL.homeDirectory.path(percentEncoded: false),
            "HOMEBREW_NO_AUTO_UPDATE": "1",
            "HOMEBREW_NO_AUTOREMOVE": "1",
            "HOMEBREW_NO_ENV_HINTS": "1",
            "PIP_BREAK_SYSTEM_PACKAGES": "1",
            "PIP_DISABLE_PIP_VERSION_CHECK": "1",
            "LANG": "en_US.UTF-8",
        ]
    }
}
