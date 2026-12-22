import Core
import Foundation

struct ToolChecker: Sendable {
    let reader: any ProcessRunning
    var interval = Duration.seconds(2)
    var attempts = 30

    func check(_ command: CleanupCommand) async throws {
        switch command {
        case .dockerBuildCache, .dockerImages, .dockerContainers, .dockerVolume:
            try await checkDocker()
        case let .simulatorContents(id), let .simulatorDevice(id):
            guard let device = try await devices().values.joined().first(where: { $0.udid == id }) else {
                throw CleanupObstacle.missing
            }

            guard device.isShutdown else { throw CleanupObstacle.simulatorRunning }
        case let .simulatorRuntime(ids):
            guard let runtime = try await runtime(ids) else { throw CleanupObstacle.missing }

            guard runtime.records == ids else { throw CleanupObstacle.changed }

            let devices = try await devices()[runtime.runtimeIdentifier] ?? []

            guard devices.allSatisfy(\.isShutdown) else { throw CleanupObstacle.simulatorRunning }
        }
    }

    func confirm(_ command: CleanupCommand) async throws {
        guard case let .simulatorRuntime(ids) = command else { return }

        for _ in 0..<attempts {
            guard try await runtime(ids) != nil else { return }

            try await Task.sleep(for: interval)
        }

        throw CleanupObstacle.runtimeRemains
    }

    private func runtime(_ ids: [UUID]) async throws -> SimctlRuntime? {
        try SimctlRuntime.parse(await reader.run(.simulatorRuntimes).stdout)
            .first { !Set($0.records).isDisjoint(with: ids) }
    }

    private func checkDocker() async throws {
        let endpoint = try await reader.run(.dockerEndpoint).stdout

        guard endpoint.starts(with: Data("unix://".utf8)) else { throw CleanupObstacle.remoteTool }
    }

    private func devices() async throws -> [String: [SimctlDevice]] {
        try SimctlDevice.parse(await reader.run(.simulators).stdout)
    }
}
