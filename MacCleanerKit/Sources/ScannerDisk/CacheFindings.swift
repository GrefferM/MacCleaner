import Core
import Foundation

struct CacheFindings: Sendable {
    private static let roots = ["Library/Caches", ".cache"]

    let files: any FileReading
    let home: URL
    var reported: [ReportedCache] = []
    var claimed: [URL] = []

    private var group: String { String(localized: .cachesGroup) }

    func collect() async throws -> [Finding] {
        let index = OwnerIndex(files: files, home: home)
        let folders = Self.roots.flatMap { root in candidates(in: home.appending(path: root)) }
        let byPath = Dictionary(reported.map { (Self.key($0.url), $0) }) { first, _ in first }
        let known = Set(folders.map(Self.key))
        let outside = reported.filter { !known.contains(Self.key($0.url)) && !isUnderRoot($0.url) }
        let sizes = try await files.sizes(of: folders + outside.map(\.url))

        let inside = folders.compactMap { url -> Finding? in
            guard let size = sizes[url] else { return nil }

            let owner = byPath[Self.key(url)].map(Self.owner) ?? index.owner(of: url.lastPathComponent)

            return finding(url, size: size, owner: owner, title: url.lastPathComponent)
        }

        let tools = outside.compactMap { reported -> Finding? in
            guard let size = sizes[reported.url] else { return nil }

            return finding(reported.url, size: size, owner: Self.owner(reported), title: reported.command.tool)
        }

        return (inside + tools).sorted { ($0.size ?? 0) > ($1.size ?? 0) }
    }

    private func candidates(in root: URL) -> [URL] {
        ((try? files.contents(of: root)) ?? []).filter { !$0.lastPathComponent.hasPrefix(".") && !isClaimed($0) }
    }

    private func isUnderRoot(_ url: URL) -> Bool {
        Self.roots.map { home.appending(path: $0) }.contains { url.isSameOrInside($0) || $0.isInside(url) }
    }

    private func isClaimed(_ url: URL) -> Bool {
        claimed.contains { $0.isSameOrInside(url) }
    }

    private func finding(_ url: URL, size: Int64, owner: CacheOwner, title: String) -> Finding {
        let reclaimable = owner.reclaimable(of: size)

        return Finding(
            id: "disk.cache.\(url.path(percentEncoded: false))",
            scanner: .disk,
            group: group,
            title: title,
            summary: String(localized: owner.summary(title: title)),
            category: .caches,
            paths: [url],
            size: size,
            reclaimable: reclaimable,
            facts: [
                FactSection(.factsOrigin, [Fact(.factOwner, owner.name), Fact(.factMatch, owner.match)]),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ],
            flags: owner.flags,
            owner: owner.kind,
            removal: .trash,
            proposal: owner.proposal
        )
    }

    private static func key(_ url: URL) -> String {
        url.components.joined(separator: "/")
    }

    private static func owner(_ reported: ReportedCache) -> CacheOwner {
        .reported(tool: reported.command.tool, command: reported.command.commandLine)
    }
}
