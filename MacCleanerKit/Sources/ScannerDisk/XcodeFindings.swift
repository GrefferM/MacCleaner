import Core
import Foundation

struct XcodeFindings: Sendable {
    private struct Spec {
        let url: URL
        let title: String
        let summary: LocalizedStringResource
        let proposal: SafetyProposal
        var isReclaimable = true
        var removal = Removal.trash
    }

    private static let group = "Xcode"
    private static let owner = Owner.apps([Owner.App(name: "Xcode", bundleID: "com.apple.dt.Xcode")])
    private static let simctl = Removal.command("xcrun simctl")
    private static let deviceSupportSuffix = "DeviceSupport"

    let files: any FileReading
    let home: URL

    private var xcode: URL { home.appending(path: "Library/Developer/Xcode") }
    private var simulatorsRoot: URL { home.appending(path: "Library/Developer/CoreSimulator/Devices") }

    func collect() async throws -> [Finding] {
        let devices = SimulatorDevices.read(in: simulatorsRoot, files: files)
        let specs = [derivedData, archives] + deviceSupport + [simulators]
        let sizes = try await files.sizes(of: specs.map(\.url) + devices.map(\.url))

        let children = devices
            .compactMap { device in sizes[device.url].map { deviceFinding(device, size: $0) } }
            .sorted { ($0.size ?? 0, $1.title) > ($1.size ?? 0, $0.title) }

        return specs.compactMap { spec in
            sizes[spec.url].map { finding(spec, size: $0, children: spec.url == simulatorsRoot ? children : []) }
        }
    }

    private var derivedData: Spec {
        Spec(
            url: xcode.appending(path: "DerivedData"),
            title: "DerivedData",
            summary: .xcodeDerivedDataSummary,
            proposal: SafetyProposal(.safe, because: .xcodeDerivedDataSafety)
        )
    }

    private var archives: Spec {
        Spec(
            url: xcode.appending(path: "Archives"),
            title: String(localized: .xcodeArchivesTitle),
            summary: .xcodeArchivesSummary,
            proposal: SafetyProposal(.risky, because: .xcodeArchivesSafety),
            isReclaimable: false
        )
    }

    private var deviceSupport: [Spec] {
        ((try? files.contents(of: xcode)) ?? [])
            .filter { $0.lastPathComponent.hasSuffix(Self.deviceSupportSuffix) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .map { url in
                Spec(
                    url: url,
                    title: url.lastPathComponent,
                    summary: .xcodeDeviceSupportSummary,
                    proposal: SafetyProposal(.safe, because: .xcodeDeviceSupportSafety)
                )
            }
    }

    private var simulators: Spec {
        Spec(
            url: simulatorsRoot,
            title: String(localized: .xcodeSimulatorsTitle),
            summary: .xcodeSimulatorsSummary,
            proposal: SafetyProposal(.review, because: .xcodeSimulatorsSafety),
            removal: Self.simctl
        )
    }

    private func deviceFinding(_ device: SimulatorDevice, size: Int64) -> Finding {
        Finding(
            id: "disk.xcode.simulator.\(device.url.lastPathComponent)",
            scanner: .disk,
            group: Self.group,
            title: device.name,
            summary: String(localized: .xcodeSimulatorSummary),
            subtitle: device.system,
            category: .xcode,
            paths: [device.url],
            size: size,
            reclaimable: size,
            facts: [
                FactSection(
                    .factsOrigin,
                    [Fact(.factSource, "Xcode, CoreSimulator"), Fact(.factSystem, device.system)]
                ),
                FactSection.amount(size: size, reclaimable: size),
            ],
            owner: Self.owner,
            removal: Self.simctl,
            proposal: SafetyProposal(.review, because: .xcodeSimulatorsSafety)
        )
    }

    private func finding(_ spec: Spec, size: Int64, children: [Finding]) -> Finding {
        let measured = spec.isReclaimable ? size : nil
        let reclaimable = children.isEmpty ? measured : children.reduce(0) { $0 + ($1.reclaimable ?? 0) }

        return Finding(
            id: "disk.xcode.\(spec.url.lastPathComponent)",
            scanner: .disk,
            group: Self.group,
            title: spec.title,
            summary: String(localized: spec.summary),
            category: .xcode,
            paths: [spec.url],
            size: size,
            reclaimable: reclaimable,
            facts: [
                FactSection(.factsOrigin, [Fact(.factSource, "Xcode")]),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ],
            owner: Self.owner,
            children: children.isEmpty ? nil : children,
            removal: spec.removal,
            proposal: spec.proposal
        )
    }
}
