import Core
import Foundation

struct CacheFindings: Sendable {
    private struct Entry {
        let url: URL
        let size: Int64
    }

    private static let roots = ["Library/Caches", ".cache"]

    let files: any FileReading
    let home: URL

    private var group: String { String(localized: .cachesGroup) }

    func collect() throws -> [Finding] {
        let index = OwnerIndex(files: files, home: home)

        return try measuredEntries().compactMap { entry in
            let owner = index.owner(of: entry.url.lastPathComponent)

            return owner == .system ? nil : folderFinding(entry, owner: owner)
        }
    }

    private func measuredEntries() throws -> [Entry] {
        try Self.roots.flatMap { root in
            let entries = (try? files.contents(of: home.appending(path: root))) ?? []

            return try entries.compactMap { url -> Entry? in
                guard !url.lastPathComponent.hasPrefix(".") else { return nil }

                let size = try files.allocatedSize(of: url).bytes

                return size > 0 ? Entry(url: url, size: size) : nil
            }
        }
        .sorted { $0.size > $1.size }
    }

    private func folderFinding(_ entry: Entry, owner: CacheOwner) -> Finding {
        let name = entry.url.lastPathComponent

        return Finding(
            id: "disk.cache.\(entry.url.path(percentEncoded: false))",
            scanner: .disk,
            group: group,
            title: name,
            summary: String(localized: summary(owner, title: name)),
            category: .caches,
            paths: [entry.url],
            size: entry.size,
            reclaimable: entry.size,
            facts: facts(owner, size: entry.size),
            flags: Self.flags(owner),
            owner: Self.owner(owner),
            proposal: proposal(owner)
        )
    }

    private static func owner(_ owner: CacheOwner) -> Owner? {
        switch owner {
        case let .apps(apps, _): .apps(apps.map { Owner.App(name: $0.name, bundleID: $0.bundleID) })
        case let .tool(name, _, _): .tool(name)
        case let .missingApp(id): .missingApp(id)
        case .unknown: .unknown
        case .system: nil
        }
    }

    private func facts(_ owner: CacheOwner, size: Int64) -> [FactSection] {
        let amount = FactSection.amount(size: size, reclaimable: size)

        guard let name = ownerName(owner), let match = match(owner) else { return [amount] }

        return [FactSection(.factsOrigin, [Fact(.factOwner, name), Fact(.factMatch, match)]), amount]
    }

    private func ownerName(_ owner: CacheOwner) -> String? {
        switch owner {
        case let .apps(apps, _): apps.map(\.name).joined(separator: ", ")
        case let .tool(name, _, _): String(localized: .cacheOwnerTool(name: name))
        case let .missingApp(id): String(localized: .cacheOwnerMissing(id: id))
        case .unknown: String(localized: .cacheOwnerUnknown)
        case .system: nil
        }
    }

    private func match(_ owner: CacheOwner) -> String? {
        switch owner {
        case let .apps(apps, .bundleID):
            String(localized: .cacheMatchBundleId(id: apps.map(\.bundleID).joined(separator: ", ")))
        case .apps(_, .name):
            String(localized: .cacheMatchAppName)
        case let .apps(apps, .vendor):
            String(localized: .cacheMatchVendor(id: apps.map(\.bundleID).joined(separator: ", ")))
        case let .tool(_, location, true):
            String(localized: .cacheMatchTool(location: location))
        case let .tool(name, location, false):
            String(localized: .cacheMatchToolSimilar(name: name, location: location))
        case .missingApp:
            String(localized: .cacheMatchMissingApp)
        case .unknown:
            String(localized: .cacheMatchUnknown)
        case .system:
            nil
        }
    }

    private func summary(_ owner: CacheOwner, title: String) -> LocalizedStringResource {
        switch owner {
        case .apps: .cacheAppSummary(name: title)
        case .tool: .cacheToolSummary(name: title)
        case .missingApp: .cacheLeftoverSummary(id: title)
        case .system, .unknown: .cacheUnknownSummary(name: title)
        }
    }

    private func proposal(_ owner: CacheOwner) -> SafetyProposal {
        switch owner {
        case .apps: SafetyProposal(.review, because: .cacheAppSafety)
        case .tool(_, _, true): SafetyProposal(.safe, because: .cacheToolSafety)
        case .tool(_, _, false): SafetyProposal(.review, because: .cacheToolSimilarSafety)
        case .missingApp: SafetyProposal(.review, because: .cacheLeftoverSafety)
        case .unknown: SafetyProposal(.review, because: .cacheUnknownSafety)
        case .system: SafetyProposal(.protected, because: .cacheUnknownSafety)
        }
    }

    private static func flags(_ owner: CacheOwner) -> Set<Flag> {
        guard case .missingApp = owner else { return [] }

        return [.ownerMissing]
    }
}
