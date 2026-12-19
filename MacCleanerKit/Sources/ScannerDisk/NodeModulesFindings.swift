import Core
import Foundation

struct NodeModulesFindings: Sendable {
    private static let group = "node_modules"

    private static let lockFiles = [
        "package-lock.json", "npm-shrinkwrap.json", "yarn.lock", "pnpm-lock.yaml", "bun.lock", "bun.lockb",
    ]

    let files: any FileReading
    let home: URL

    func collect() throws -> [Finding] {
        let found = try files.directories(
            named: Self.group,
            in: home,
            excluding: [home.appending(path: "Library")]
        )

        return try found.compactMap(finding).sorted { ($0.size ?? 0) > ($1.size ?? 0) }
    }

    private func finding(_ url: URL) throws -> Finding? {
        let project = url.deletingLastPathComponent()

        guard files.exists(project.appending(path: "package.json")) else { return nil }

        let size = try files.allocatedSize(of: url).bytes

        guard size > 0 else { return nil }

        let lock = Self.lockFiles.first { files.exists(project.appending(path: $0)) }
        let lockName = lock ?? String(localized: .nodeLockMissing)
        let name = project.lastPathComponent

        return Finding(
            id: "disk.node.\(url.path(percentEncoded: false))",
            scanner: .disk,
            group: Self.group,
            title: name,
            summary: String(localized: .nodeSummary(project: name)),
            category: .node,
            paths: [url],
            size: size,
            reclaimable: size,
            facts: [
                FactSection(.factsOrigin, [Fact(.factProject, shortened(project)), Fact(.factLockFile, lockName)]),
                FactSection.amount(size: size, reclaimable: size),
            ],
            proposal: proposal(lock)
        )
    }

    private func proposal(_ lock: String?) -> SafetyProposal {
        guard let lock else { return SafetyProposal(.review, because: .nodeNoLockSafety) }

        return SafetyProposal(.safe, because: .nodeLockSafety(lock: lock))
    }

    private func shortened(_ url: URL) -> String {
        let home = home.standardizedFileURL.pathComponents
        let parts = url.standardizedFileURL.pathComponents

        guard parts.starts(with: home) else { return url.path(percentEncoded: false) }

        return (["~"] + parts.dropFirst(home.count)).joined(separator: "/")
    }
}
