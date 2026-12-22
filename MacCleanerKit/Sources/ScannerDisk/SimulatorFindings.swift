import Core
import Foundation

struct SimulatorFindings: Sendable {
    private static let group = "Xcode"
    private static let owner = Owner.apps([Owner.App(name: "Xcode", bundleID: "com.apple.dt.Xcode")])
    private static let emptyLimit: Int64 = 50_000_000

    let files: any FileReading
    let runner: any ProcessRunning
    let home: URL

    private var root: URL { SimulatorFolder.devices(home: home) }

    func collect() async throws -> [Finding] {
        guard files.exists(root) else { return [] }

        let devices = SimulatorDevices.read(in: root, files: files)
        let sizes = try await files.sizes(of: [root] + devices.map(\.url))
        let unavailable = try await unavailable()

        let listed: [Finding] = devices.compactMap { device in
            guard let size = sizes[device.url] else { return nil }

            let id = UUID(uuidString: device.url.lastPathComponent)
            let isAvailable = id.map(unavailable.contains) != true

            return finding(device, id: id, size: size, isAvailable: isAvailable)
        }

        let children = listed.sorted { ($0.size ?? 0, $1.title) > ($1.size ?? 0, $0.title) }

        let folder = sizes[root].map { finding(size: $0, children: children) }
        let runtimes = try await runtimes()
        let newest = SimulatorDevices.newest(runtimes.map(\.runtimeIdentifier))

        return [folder].compactMap(\.self) + runtimes.map { runtime in
            finding(runtime, devices: devices, isNewest: newest.contains(runtime.runtimeIdentifier))
        }
    }

    private func unavailable() async throws -> Set<UUID> {
        try await read(.simulators) { output in
            let devices = try SimctlDevice.parse(output).values.flatMap(\.self)

            return Set(devices.filter { $0.isAvailable == false }.map(\.udid))
        } ?? []
    }

    private func runtimes() async throws -> [SimctlRuntime] {
        try await read(.simulatorRuntimes, parse: SimctlRuntime.parse) ?? []
    }

    private func read<Value>(_ command: AllowedCommand, parse: (Data) throws -> Value) async throws -> Value? {
        do {
            return try parse(await runner.run(command).stdout)
        } catch let error as CancellationError {
            throw error
        } catch {
            return nil
        }
    }

    private func finding(size: Int64, children: [Finding]) -> Finding {
        let reclaimable = children.isEmpty ? size : children.reduce(0) { $0 + ($1.reclaimable ?? 0) }

        return Finding(
            id: "disk.xcode.\(root.lastPathComponent)",
            scanner: .disk,
            group: Self.group,
            title: String(localized: .xcodeSimulatorsTitle),
            summary: String(localized: .xcodeSimulatorsSummary),
            category: .xcode,
            paths: [root],
            size: size,
            reclaimable: reclaimable,
            facts: [
                FactSection(.factsOrigin, [Fact(.factSource, "Xcode")]),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ],
            owner: Self.owner,
            children: children.isEmpty ? nil : children,
            removal: children.isEmpty ? .blocked(String(localized: .xcodeSimulatorsUnlisted)) : .parts,
            proposal: SafetyProposal(.review, because: .xcodeSimulatorsSafety)
        )
    }

    private func finding(_ device: SimulatorDevice, id: UUID?, size: Int64, isAvailable: Bool) -> Finding {
        let isEmpty = isAvailable && size < Self.emptyLimit
        let reclaimable = isEmpty ? 0 : size
        let command = id.map(isAvailable ? CleanupCommand.simulatorContents : CleanupCommand.simulatorDevice)

        return Finding(
            id: "disk.xcode.simulator.\(device.url.lastPathComponent)",
            scanner: .disk,
            group: Self.group,
            title: device.name,
            summary: String(localized: .xcodeSimulatorSummary),
            subtitle: device.system,
            category: .xcode,
            paths: [device.url],
            size: size,
            reclaimable: reclaimable,
            facts: [
                FactSection(
                    .factsOrigin,
                    [Fact(.factSource, "Xcode, CoreSimulator"), Fact(.factSystem, device.system)]
                ),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ],
            owner: Self.owner,
            removal: isEmpty
                ? .blocked(String(localized: .xcodeSimulatorEmpty))
                : command.map(Removal.command) ?? .unsupported,
            proposal: isAvailable
                ? SafetyProposal(.review, because: .xcodeSimulatorSafety(system: device.system))
                : SafetyProposal(.review, because: .xcodeSimulatorOrphan(system: device.system))
        )
    }

    private func finding(_ runtime: SimctlRuntime, devices: [SimulatorDevice], isNewest: Bool) -> Finding {
        let system = SimulatorDevices.system(runtime.runtimeIdentifier)
        let count = devices.count { $0.runtime == runtime.runtimeIdentifier }

        return Finding(
            id: "disk.xcode.runtime.\(runtime.runtimeIdentifier)",
            scanner: .disk,
            group: Self.group,
            title: String(localized: .xcodeRuntimeTitle(system: system)),
            summary: String(localized: .xcodeRuntimeSummary),
            subtitle: String(localized: .xcodeRuntimeSubtitle(count: count)),
            category: .xcode,
            size: runtime.sizeBytes,
            reclaimable: runtime.sizeBytes,
            facts: [
                FactSection(
                    .factsOrigin,
                    [
                        Fact(.factSource, "Xcode, CoreSimulator"),
                        Fact(.factFoundBy, AllowedCommand.simulatorRuntimes.commandLine),
                    ]
                ),
                FactSection.amount(size: runtime.sizeBytes, reclaimable: runtime.sizeBytes),
            ],
            owner: Self.owner,
            removal: runtime.isDeletable
                ? .command(.simulatorRuntime(runtime.records))
                : .blocked(String(localized: .xcodeRuntimeLocked)),
            proposal: isNewest
                ? SafetyProposal(.risky, because: .xcodeRuntimeNewest)
                : SafetyProposal(.review, because: .xcodeRuntimeSafety)
        )
    }
}
