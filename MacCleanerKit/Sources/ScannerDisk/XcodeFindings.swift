import Core
import Foundation

struct XcodeFindings: Sendable {
    private static let group = "Xcode"
    private static let owner = Owner.apps([Owner.App(name: "Xcode", bundleID: "com.apple.dt.Xcode")])
    private static let deviceSupportSuffix = "DeviceSupport"

    let files: any FileReading
    let home: URL

    private var xcode: URL { home.appending(path: "Library/Developer/Xcode") }
    private var simulators: URL { home.appending(path: "Library/Developer/CoreSimulator/Devices") }

    func collect() throws -> [Finding] {
        let derivedData = try finding(
            at: xcode.appending(path: "DerivedData"),
            title: "DerivedData",
            summary: .xcodeDerivedDataSummary,
            proposal: SafetyProposal(.safe, because: .xcodeDerivedDataSafety),
            isReclaimable: true
        )

        let archives = try finding(
            at: xcode.appending(path: "Archives"),
            title: String(localized: .xcodeArchivesTitle),
            summary: .xcodeArchivesSummary,
            proposal: SafetyProposal(.risky, because: .xcodeArchivesSafety),
            isReclaimable: false
        )

        let simulators = try finding(
            at: simulators,
            title: String(localized: .xcodeSimulatorsTitle),
            summary: .xcodeSimulatorsSummary,
            proposal: SafetyProposal(.review, because: .xcodeSimulatorsSafety),
            isReclaimable: true
        )

        return [derivedData, archives].compactMap(\.self) + (try deviceSupport()) + [simulators].compactMap(\.self)
    }

    private func deviceSupport() throws -> [Finding] {
        let entries = (try? files.contents(of: xcode)) ?? []

        return try entries
            .filter { $0.lastPathComponent.hasSuffix(Self.deviceSupportSuffix) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { url in
                try finding(
                    at: url,
                    title: url.lastPathComponent,
                    summary: .xcodeDeviceSupportSummary,
                    proposal: SafetyProposal(.safe, because: .xcodeDeviceSupportSafety),
                    isReclaimable: true
                )
            }
    }

    private func finding(
        at url: URL,
        title: String,
        summary: LocalizedStringResource,
        proposal: SafetyProposal,
        isReclaimable: Bool
    ) throws -> Finding? {
        guard files.exists(url) else { return nil }

        let size = try files.allocatedSize(of: url).bytes
        let reclaimable = isReclaimable ? size : nil

        guard size > 0 else { return nil }

        return Finding(
            id: "disk.xcode.\(url.lastPathComponent)",
            scanner: .disk,
            group: Self.group,
            title: title,
            summary: String(localized: summary),
            category: .xcode,
            paths: [url],
            size: size,
            reclaimable: reclaimable,
            facts: [
                FactSection(.factsOrigin, [Fact(.factSource, "Xcode")]),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ],
            owner: Self.owner,
            proposal: proposal
        )
    }
}
