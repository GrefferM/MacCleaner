import Core
import Foundation

struct AppFindings: Sendable {
    private static let staleMonths = 3

    let files: any FileReading
    let home: URL
    var now = Date.now

    private var group: String { String(localized: .appsGroup) }

    private var staleSince: Date {
        Calendar.current.date(byAdding: .month, value: -Self.staleMonths, to: now) ?? now
    }

    func collect() async throws -> [Finding] {
        let bundles = AppBundles.all(files: files, home: home)
        let sizes = try await files.sizes(of: bundles)

        return bundles
            .compactMap { url in sizes[url].map { finding(url, size: $0) } }
            .sorted { ($0.size ?? 0) > ($1.size ?? 0) }
    }

    private func finding(_ url: URL, size: Int64) -> Finding {
        let info = AppBundles.info(of: url, files: files)
        let name = AppBundles.name(of: url)
        let bundleID = info?["CFBundleIdentifier"] as? String ?? ""
        let version = info?["CFBundleShortVersionString"] as? String
        let used = files.lastUsed(url)
        let isStale = used.map { $0 < staleSince } ?? true
        let usedText = used.map { $0.formatted(date: .long, time: .omitted) } ?? String(localized: .appsNeverUsed)
        let reclaimable = isStale ? size : nil

        return Finding(
            id: "disk.app.\(url.path(percentEncoded: false))",
            scanner: .disk,
            group: group,
            title: name,
            summary: String(localized: .appsSummary(name: name)),
            subtitle: String(localized: subtitle(used: used)),
            category: .apps,
            paths: [url],
            size: size,
            reclaimable: reclaimable,
            facts: [
                FactSection(
                    .factsOrigin,
                    [Fact(.factVersion, version ?? "—"), Fact(.factLastUsed, usedText)]
                ),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ],
            flags: isStale ? [.unused] : [],
            owner: bundleID.isEmpty ? nil : .apps([Owner.App(name: name, bundleID: bundleID)]),
            proposal: SafetyProposal(.review, because: isStale ? .appsStaleSafety : .appsSafety)
        )
    }

    private func subtitle(used: Date?) -> LocalizedStringResource {
        guard let used else { return .appsSubtitleUnknown }

        return .appsSubtitleUsed(date: used.formatted(date: .abbreviated, time: .omitted))
    }
}
