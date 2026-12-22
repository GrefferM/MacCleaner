import Core
import Foundation

public struct ToolRunner: ToolRunning {
    private static let timeout = Duration.seconds(900)

    private let checker: ToolChecker
    private let launcher: any CommandLaunching
    private let meter: @Sendable (CleanupCommand) -> SpaceMeter?

    public init(runner: ProcessRunner, files: any FileReading, home: URL = .homeDirectory) {
        self.init(checker: ToolChecker(reader: runner, files: files), launcher: runner) { command in
            command.measured(home: home).map { SpaceMeter(files: files, url: $0) }
        }
    }

    init(
        checker: ToolChecker,
        launcher: any CommandLaunching,
        meter: @escaping @Sendable (CleanupCommand) -> SpaceMeter?
    ) {
        self.checker = checker
        self.launcher = launcher
        self.meter = meter
    }

    @concurrent
    public func run(_ command: CleanupCommand) async throws -> Int64? {
        do {
            try await checker.check(command)

            let meter = meter(command)
            let before = meter?.size()

            for step in command.steps {
                _ = try await launcher.launch(command.executables, step, timeout: Self.timeout)
            }

            try await checker.confirm(command)

            guard let meter, let before else { return nil }

            return await meter.freed(since: before)
        } catch CommandError.notInstalled {
            throw CleanupObstacle.toolMissing
        } catch CommandError.timedOut {
            throw CleanupObstacle.toolTimedOut
        } catch let CommandError.failed(_, message) {
            throw CleanupObstacle.tool(message.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
}
