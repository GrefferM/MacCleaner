import Core
import Foundation
import Inventory

struct AppsFindings: Sendable {
    private enum Origin {
        case appStore
        case apple
        case manual
    }

    let files: any FileReading
    let home: URL
    var now = Date.now

    func collect(skipping known: Set<[String]>) async throws -> [Finding] {
        let apps = AppBundles.all(files: files, home: home).filter { app in
            !known.contains(app.components) && files.resolved(app).components == app.components
        }
        let sizes = try await files.sizes(of: apps, skippingUnreadable: true)
        let everything = AppBundles.all(files: files, home: home).filter {
            files.resolved($0).components == $0.components
        }
        let data = try await AppDataFinder(files: files, home: home).collect(for: everything)

        return apps.map { finding($0, size: sizes[$0], data: data[$0] ?? []) }
    }

    private func finding(_ url: URL, size: Int64?, data: [AttachedItem]) -> Finding {
        let info = AppBundles.info(of: url, files: files)
        let name = AppBundles.name(of: url)
        let bundleID = info?["CFBundleIdentifier"] as? String ?? ""
        let version = (info?["CFBundleShortVersionString"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        let origin = origin(url, bundleID: bundleID)
        let used = files.lastUsed(url)
        let isStale = origin != .apple && (used.map { $0 < Staleness.since(now) } ?? true)
        let reclaimable = isStale ? size : nil
        let usedText = used?.formatted(date: .long, time: .omitted) ?? String(localized: .installedUnknown)

        return Finding(
            id: "installed.app.\(url.path(percentEncoded: false))",
            scanner: .installed,
            group: String(localized: group(origin)),
            title: name,
            summary: String(localized: .installedAppSummary(name: name)),
            subtitle: version ?? url.tildePath(home: home),
            category: .apps,
            paths: [url],
            size: size,
            reclaimable: reclaimable,
            source: source(origin),
            facts: [
                FactSection(.installedFactsOrigin, [Fact(.installedFactVersion, version ?? "—")]),
                FactSection(.installedFactsUsage, [Fact(.installedFactLastUsed, usedText)]),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ] + dataFacts(data),
            flags: isStale ? [.unused] : [],
            owner: bundleID.isEmpty ? .tool(name) : .apps([Owner.App(name: name, bundleID: bundleID)]),
            removal: removal(url, bundleID: bundleID, origin: origin),
            attachments: data,
            proposal: proposal(origin)
        )
    }

    private func removal(_ url: URL, bundleID: String, origin: Origin) -> Removal {
        guard origin != .apple else { return .unsupported }

        guard bundleID != Bundle.main.bundleIdentifier else { return .blocked(String(localized: .installedAppSelf)) }

        return files.isWritable(url) ? .trash : .blocked(String(localized: .installedAppFinder))
    }

    private func dataFacts(_ data: [AttachedItem]) -> [FactSection] {
        guard !data.isEmpty else { return [] }

        let size = data.reduce(0) { $0 + $1.size }.formatted(.byteCount(style: .file))
        let places = Array(Set(data.map(\.place))).sorted().formatted(.list(type: .and))

        return [
            FactSection(
                .installedFactsData,
                [Fact(.installedFactDataSize, size), Fact(.installedFactDataPlaces, places)]
            )
        ]
    }

    private func origin(_ url: URL, bundleID: String) -> Origin {
        if files.exists(url.appending(path: "Contents/_MASReceipt/receipt")) {
            return .appStore
        }

        return bundleID.hasPrefix(PackageReceipt.applePrefix) ? .apple : .manual
    }

    private func group(_ origin: Origin) -> LocalizedStringResource {
        switch origin {
        case .appStore: .installedAppsStoreGroup
        case .apple: .installedAppsAppleGroup
        case .manual: .installedAppsManualGroup
        }
    }

    private func source(_ origin: Origin) -> Source {
        switch origin {
        case .appStore: .appStore
        case .apple: .system
        case .manual: .appBundle
        }
    }

    private func proposal(_ origin: Origin) -> SafetyProposal {
        switch origin {
        case .appStore: SafetyProposal(.review, because: .installedAppStoreSafety)
        case .apple: SafetyProposal(.protected, because: .installedAppAppleSafety)
        case .manual: SafetyProposal(.review, because: .installedAppManualSafety)
        }
    }
}
