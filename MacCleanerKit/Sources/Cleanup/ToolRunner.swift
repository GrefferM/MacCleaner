import Core
import Foundation

public struct ToolRunner: ToolRunning {
    private static let timeout = Duration.seconds(900)

    private let reader: any ProcessRunning
    private let launcher: any CommandLaunching
    private let meter: SpaceMeter

    public init(runner: ProcessRunner, files: any FileReading, home: URL = .homeDirectory) {
        self.init(
            reader: runner,
            launcher: runner,
            meter: SpaceMeter(files: files, url: DockerDisk.url(home: home))
        )
    }

    init(reader: any ProcessRunning, launcher: any CommandLaunching, meter: SpaceMeter) {
        self.reader = reader
        self.launcher = launcher
        self.meter = meter
    }

    @concurrent
    public func run(_ command: CleanupCommand) async throws -> Int64? {
        do {
            let endpoint = try await reader.run(.dockerEndpoint)

            guard Self.text(endpoint.stdout).hasPrefix("unix://") else { throw CleanupObstacle.remoteTool }

            let before = meter.size()

            _ = try await launcher.launch(command.executables, command.arguments, timeout: Self.timeout)

            guard let before else { return nil }

            return await meter.freed(since: before)
        } catch CommandError.notInstalled {
            throw CleanupObstacle.toolMissing
        } catch CommandError.timedOut {
            throw CleanupObstacle.toolTimedOut
        } catch let CommandError.failed(_, message) {
            throw CleanupObstacle.tool(message.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    private static func text(_ data: Data) -> String {
        (String(bytes: data, encoding: .utf8) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
