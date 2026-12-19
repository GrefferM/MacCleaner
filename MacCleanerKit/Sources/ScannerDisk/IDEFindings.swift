import Core
import Foundation

struct IDEFindings: Sendable {
    private enum Part: CaseIterable {
        case caches
        case config
        case logs

        var root: String {
            switch self {
            case .caches: "Library/Caches/JetBrains"
            case .config: "Library/Application Support/JetBrains"
            case .logs: "Library/Logs/JetBrains"
            }
        }
    }

    private enum State {
        case current
        case old(installed: String)
        case removed
    }

    private static let group = "JetBrains"

    let files: any FileReading
    let home: URL

    func collect() throws -> [Finding] {
        let apps = JetBrainsApps.installed(files: files, home: home)

        let directories = Part.allCases.flatMap { part in
            ((try? files.contents(of: home.appending(path: part.root))) ?? []).map(\.lastPathComponent)
        }

        let versions = Set(directories.filter { JetBrainsApps.product(of: $0) != nil })

        return try versions.sorted().compactMap { try finding(for: $0, apps: apps) }
    }

    private func finding(for directory: String, apps: [JetBrainsApp]) throws -> Finding? {
        guard let product = JetBrainsApps.product(of: directory),
            let version = JetBrainsApps.version(of: directory)
        else { return nil }

        let owners = apps.filter { $0.product == product }
        let state = state(of: directory, owners: owners)
        let children = try Part.allCases.compactMap { try part($0, of: directory, state: state) }

        guard !children.isEmpty else { return nil }

        let title = "\(product) \(version)"
        let size = children.reduce(0) { $0 + ($1.size ?? 0) }
        let reclaimable = children.reduce(0) { $0 + ($1.reclaimable ?? 0) }
        let owner = owners.isEmpty ? String(localized: .ideOwnerMissing) : owners.map(\.name).joined(separator: ", ")
        let apps = owners.map { Owner.App(name: $0.name, bundleID: $0.bundleID) }

        return Finding(
            id: "disk.ide.\(directory)",
            scanner: .disk,
            group: Self.group,
            title: title,
            summary: String(localized: .ideSummary(name: title)),
            subtitle: subtitle(state),
            category: .ide,
            size: size,
            reclaimable: reclaimable,
            facts: [
                FactSection(.factsOrigin, [Fact(.factOwner, owner), Fact(.factVersion, version)] + installed(state)),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ],
            flags: owners.isEmpty ? [.ownerMissing] : [],
            owner: owners.isEmpty ? .missingApp(product) : .apps(apps),
            children: children,
            proposal: SafetyProposal(.review, because: .ideSafety)
        )
    }

    private func state(of directory: String, owners: [JetBrainsApp]) -> State {
        if owners.contains(where: { $0.dataDirectory == directory }) {
            return .current
        }

        guard let newest = owners.max(by: { $0.dataDirectory < $1.dataDirectory }) else { return .removed }

        return .old(installed: JetBrainsApps.version(of: newest.dataDirectory) ?? newest.version)
    }

    private func part(_ part: Part, of directory: String, state: State) throws -> Finding? {
        let url = home.appending(path: part.root).appending(path: directory)

        guard files.exists(url) else { return nil }

        let size = try files.allocatedSize(of: url).bytes

        guard size > 0 else { return nil }

        let proposal = proposal(part, state: state)
        let reclaimable = proposal.level == .protected ? 0 : size

        return Finding(
            id: "disk.ide.\(directory).\(part)",
            scanner: .disk,
            group: Self.group,
            title: String(localized: title(part)),
            summary: String(localized: summary(part)),
            category: .ide,
            paths: [url],
            size: size,
            reclaimable: reclaimable,
            facts: [FactSection.amount(size: size, reclaimable: reclaimable)],
            proposal: proposal
        )
    }

    private func proposal(_ part: Part, state: State) -> SafetyProposal {
        switch (part, state) {
        case (.logs, _): SafetyProposal(.safe, because: .ideLogsSafety)
        case (.caches, .current): SafetyProposal(.review, because: .ideCachesCurrentSafety)
        case (.caches, _): SafetyProposal(.safe, because: .ideCachesOldSafety)
        case (.config, .current): SafetyProposal(.protected, because: .ideConfigCurrentSafety)
        case (.config, _): SafetyProposal(.review, because: .ideConfigOldSafety)
        }
    }

    private func title(_ part: Part) -> LocalizedStringResource {
        switch part {
        case .caches: .ideCachesTitle
        case .config: .ideConfigTitle
        case .logs: .ideLogsTitle
        }
    }

    private func summary(_ part: Part) -> LocalizedStringResource {
        switch part {
        case .caches: .ideCachesSummary
        case .config: .ideConfigSummary
        case .logs: .ideLogsSummary
        }
    }

    private func subtitle(_ state: State) -> String {
        switch state {
        case .current: String(localized: .ideSubtitleCurrent)
        case let .old(installed): String(localized: .ideSubtitleOld(version: installed))
        case .removed: String(localized: .ideSubtitleRemoved)
        }
    }

    private func installed(_ state: State) -> [Fact] {
        guard case let .old(version) = state else { return [] }

        return [Fact(.factInstalledVersion, version)]
    }
}
