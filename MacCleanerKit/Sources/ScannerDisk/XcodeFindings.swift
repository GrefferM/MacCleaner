import Core
import Foundation

struct XcodeFindings: Sendable {
    private struct Spec {
        let url: URL
        let title: String
        let summary: LocalizedStringResource
        let proposal: SafetyProposal
        var isReclaimable = true
    }

    private static let group = "Xcode"
    private static let owner = Owner.apps([Owner.App(name: "Xcode", bundleID: "com.apple.dt.Xcode")])
    private static let deviceSupportSuffix = "DeviceSupport"

    let files: any FileReading
    let runner: any ProcessRunning
    let home: URL

    private var xcode: URL { home.appending(path: "Library/Developer/Xcode") }

    func collect() async throws -> [Finding] {
        let specs = [derivedData, archives] + deviceSupport
        let sizes = try await files.sizes(of: specs.map(\.url))
        let simulators = SimulatorFindings(files: files, runner: runner, home: home)

        return try await specs.compactMap { spec in sizes[spec.url].map { finding(spec, size: $0) } }
            + simulators.collect()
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

    private func finding(_ spec: Spec, size: Int64) -> Finding {
        let reclaimable = spec.isReclaimable ? size : nil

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
            removal: .trash,
            proposal: spec.proposal
        )
    }
}
