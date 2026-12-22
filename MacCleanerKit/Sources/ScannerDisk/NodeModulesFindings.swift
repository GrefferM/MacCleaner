import Core
import Foundation

struct NodeModulesFindings: Sendable {
    private static let group = "node_modules"

    private static let lockFiles = [
        "package-lock.json", "npm-shrinkwrap.json", "yarn.lock", "pnpm-lock.yaml", "bun.lock", "bun.lockb",
    ]

    let files: any FileReading
    let home: URL

    func collect() async throws -> [Finding] {
        let found = try files.directories(named: Self.group, in: home, excluding: [home.appending(path: "Library")])
        let projects = found.filter { files.exists($0.deletingLastPathComponent().appending(path: "package.json")) }
        let sizes = try await files.sizes(of: projects)

        return projects
            .compactMap { url in sizes[url].map { finding(url, size: $0) } }
            .sorted { ($0.size ?? 0) > ($1.size ?? 0) }
    }

    private func finding(_ url: URL, size: Int64) -> Finding {
        let project = url.deletingLastPathComponent()

        let lock = Self.lockFiles.first { files.exists(project.appending(path: $0)) }
        let lockName = lock ?? String(localized: .nodeLockMissing)
        let origin = [Fact(.factProject, project.tildePath(home: home)), Fact(.factLockFile, lockName)]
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
                FactSection(.factsOrigin, origin),
                FactSection.amount(size: size, reclaimable: size),
            ],
            removal: .trash,
            proposal: proposal(lock)
        )
    }

    private func proposal(_ lock: String?) -> SafetyProposal {
        guard let lock else { return SafetyProposal(.review, because: .nodeNoLockSafety) }

        return SafetyProposal(.safe, because: .nodeLockSafety(lock: lock))
    }
}
