import Core
import Foundation

public struct ServiceRunner: ServiceSwitching {
    private static let timeout = Duration.seconds(30)

    private let reader: any ProcessRunning
    private let launcher: any CommandLaunching
    private let files: any FileReading
    private let interval: Duration
    private let attempts: Int

    public init(runner: ProcessRunner, files: any FileReading) {
        self.init(reader: runner, launcher: runner, files: files)
    }

    init(
        reader: any ProcessRunning,
        launcher: any CommandLaunching,
        files: any FileReading,
        interval: Duration = .milliseconds(500),
        attempts: Int = 20
    ) {
        self.reader = reader
        self.launcher = launcher
        self.files = files
        self.interval = interval
        self.attempts = attempts
    }

    @concurrent
    public func disable(_ service: LaunchService) async throws {
        try await run(.disable(service), for: service) { status in
            status.disabled.contains(service.label) && !status.loaded.contains(service.label)
        }
    }

    @concurrent
    public func enable(_ service: LaunchService) async throws {
        guard files.exists(service.plist) else { throw CleanupObstacle.missing }

        try await run(.enable(service), for: service) { status in
            !status.disabled.contains(service.label) && status.loaded.contains(service.label)
        }
    }

    @concurrent
    public func disabledLabels() async throws -> Set<String> {
        try await status().disabled
    }

    private func run(
        _ command: ServiceCommand,
        for service: LaunchService,
        until isDone: (LaunchStatus) -> Bool
    ) async throws {
        guard service.domain == .user else { throw CleanupObstacle.unsupported }

        var message: String?

        for step in command.steps {
            do {
                _ = try await launcher.launch(ServiceCommand.executables, step, timeout: Self.timeout)
            } catch let CommandError.failed(_, reason) {
                message = reason.trimmingCharacters(in: .whitespacesAndNewlines)
            } catch CommandError.timedOut {
                message = nil
            }
        }

        for _ in 0..<attempts {
            guard try await !isDone(status()) else { return }

            try await Task.sleep(for: interval)
        }

        throw message.map(CleanupObstacle.tool) ?? .serviceRemains
    }

    private func status() async throws -> LaunchStatus {
        let list = try await reader.run(.launchctlList).stdout
        let disabled = try await reader.run(.launchctlDisabled).stdout

        return LaunchStatus.parse(list: Self.text(list), disabled: Self.text(disabled))
    }

    private static func text(_ data: Data) -> String { String(bytes: data, encoding: .utf8) ?? "" }
}
