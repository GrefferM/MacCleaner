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
    var reported: [ReportedCache] = []
    var claimed: [URL] = []

    private var group: String { String(localized: .cachesGroup) }

    func collect() throws -> [Finding] {
        let index = OwnerIndex(files: files, home: home)

        let entries = try measuredEntries()
        let byPath = Dictionary(reported.map { (Self.key($0.url), $0) }) { first, _ in first }

        let folders = entries.map { entry in
            let owner = byPath[Self.key(entry.url)].map(Self.owner) ?? index.owner(of: entry.url.lastPathComponent)

            return folderFinding(entry, owner: owner, title: entry.url.lastPathComponent)
        }

        let tools = outside(of: entries).map { entry, reported in
            folderFinding(entry, owner: Self.owner(reported), title: reported.command.tool)
        }

        return folders + tools
    }

    private func outside(of entries: [Entry]) -> [(entry: Entry, reported: ReportedCache)] {
        let roots = Self.roots.map { home.appending(path: $0).standardizedFileURL.pathComponents }
        let known = Set(entries.map { Self.key($0.url) })

        return reported.compactMap { reported in
            let components = reported.url.pathComponents

            guard !known.contains(Self.key(reported.url)),
                !roots.contains(where: { components.starts(with: $0) || $0.starts(with: components) }),
                let size = try? files.allocatedSize(of: reported.url).bytes, size > 0
            else { return nil }

            return (Entry(url: reported.url, size: size), reported)
        }
    }

    private func isClaimed(_ url: URL) -> Bool {
        let components = url.standardizedFileURL.pathComponents

        return claimed.contains { $0.standardizedFileURL.pathComponents.starts(with: components) }
    }

    private static func key(_ url: URL) -> String {
        url.standardizedFileURL.pathComponents.joined(separator: "/")
    }

    private static func owner(_ reported: ReportedCache) -> CacheOwner {
        .reported(tool: reported.command.tool, command: reported.command.commandLine)
    }

    private func measuredEntries() throws -> [Entry] {
        try Self.roots.flatMap { root in
            let entries = (try? files.contents(of: home.appending(path: root))) ?? []

            return try entries.compactMap { url -> Entry? in
                guard !url.lastPathComponent.hasPrefix("."), !isClaimed(url) else { return nil }

                let size = try files.allocatedSize(of: url).bytes

                return size > 0 ? Entry(url: url, size: size) : nil
            }
        }
        .sorted { $0.size > $1.size }
    }

    private func folderFinding(_ entry: Entry, owner: CacheOwner, title name: String) -> Finding {
        Finding(
            id: "disk.cache.\(entry.url.path(percentEncoded: false))",
            scanner: .disk,
            group: group,
            title: name,
            summary: String(localized: summary(owner, title: name)),
            category: .caches,
            paths: [entry.url],
            size: entry.size,
            reclaimable: Self.reclaimable(owner, size: entry.size),
            facts: facts(owner, size: entry.size),
            flags: Self.flags(owner),
            owner: Self.owner(owner),
            proposal: proposal(owner)
        )
    }

    private static func reclaimable(_ owner: CacheOwner, size: Int64) -> Int64 {
        switch owner {
        case .macOS, .system: 0
        default: size
        }
    }

    private static func owner(_ owner: CacheOwner) -> Owner {
        switch owner {
        case .macOS, .system: .macOS
        case let .apps(apps, _): .apps(apps.map { Owner.App(name: $0.name, bundleID: $0.bundleID) })
        case let .tool(name, _, _), let .reported(name, _): .tool(name)
        case let .missingApp(id): .missingApp(id)
        case .unknown: .unknown
        }
    }

    private func facts(_ owner: CacheOwner, size: Int64) -> [FactSection] {
        let amount = FactSection.amount(size: size, reclaimable: Self.reclaimable(owner, size: size))

        return [FactSection(.factsOrigin, [Fact(.factOwner, ownerName(owner)), Fact(.factMatch, match(owner))]), amount]
    }

    private func ownerName(_ owner: CacheOwner) -> String {
        switch owner {
        case let .apps(apps, _): apps.map(\.name).joined(separator: ", ")
        case let .tool(name, _, .system): String(localized: .cacheOwnerSystemTool(name: name))
        case let .tool(name, _, _), let .reported(name, _): String(localized: .cacheOwnerTool(name: name))
        case .macOS, .system: String(localized: .cacheOwnerMacos)
        case let .missingApp(id): String(localized: .cacheOwnerMissing(id: id))
        case .unknown: String(localized: .cacheOwnerUnknown)
        }
    }

    private func match(_ owner: CacheOwner) -> String {
        switch owner {
        case let .apps(apps, match):
            appMatch(apps, match)
        case let .tool(name, location, match):
            toolMatch(name, location: location, match: match)
        case let .macOS(_, path):
            String(localized: .cacheMatchMacos(path: path))
        case let .reported(_, command):
            String(localized: .cacheMatchReported(command: command))
        case .missingApp:
            String(localized: .cacheMatchMissingApp)
        case .unknown:
            String(localized: .cacheMatchUnknown)
        case .system:
            String(localized: .cacheMatchAppleId)
        }
    }

    private func appMatch(_ apps: [InstalledApp], _ match: CacheOwner.AppMatch) -> String {
        let ids = apps.map(\.bundleID).joined(separator: ", ")

        return switch match {
        case .bundleID: String(localized: .cacheMatchBundleId(id: ids))
        case .name: String(localized: .cacheMatchAppName)
        case .vendor: String(localized: .cacheMatchVendor(id: ids))
        }
    }

    private func toolMatch(_ name: String, location: String, match: CacheOwner.ToolMatch) -> String {
        switch match {
        case .exact: String(localized: .cacheMatchTool(location: location))
        case .similar: String(localized: .cacheMatchToolSimilar(name: name, location: location))
        case .system: String(localized: .cacheMatchSystemTool(location: location))
        }
    }

    private func summary(_ owner: CacheOwner, title: String) -> LocalizedStringResource {
        switch owner {
        case .apps: .cacheAppSummary(name: title)
        case .tool: .cacheToolSummary(name: title)
        case let .reported(tool, _): .cacheToolSummary(name: tool)
        case .macOS, .system: .cacheMacosSummary(name: title)
        case .missingApp: .cacheLeftoverSummary(id: title)
        case .unknown: .cacheUnknownSummary(name: title)
        }
    }

    private func proposal(_ owner: CacheOwner) -> SafetyProposal {
        switch owner {
        case .apps: SafetyProposal(.review, because: .cacheAppSafety)
        case .tool(_, _, .exact): SafetyProposal(.safe, because: .cacheToolSafety)
        case .reported: SafetyProposal(.safe, because: .cacheReportedSafety)
        case .tool(_, _, .similar): SafetyProposal(.review, because: .cacheToolSimilarSafety)
        case .tool(_, _, .system): SafetyProposal(.review, because: .cacheSystemToolSafety)
        case .macOS, .system: SafetyProposal(.protected, because: .cacheMacosSafety)
        case .missingApp: SafetyProposal(.review, because: .cacheLeftoverSafety)
        case .unknown: SafetyProposal(.review, because: .cacheUnknownSafety)
        }
    }

    private static func flags(_ owner: CacheOwner) -> Set<Flag> {
        guard case .missingApp = owner else { return [] }

        return [.ownerMissing]
    }
}
