import Core

extension CleanupStore {
    var quick: [QuickCleanup] {
        let safe = scans.findings.map { finding in
            let leaves = (finding.children ?? [finding]).filter { $0.isSafeToMark && runningApps(of: $0).isEmpty }

            return (category: finding.category, leaves: leaves)
        }

        let categories = DiskCategory.allCases.map { category in
            QuickCleanup(
                kind: .category(category),
                findings: safe.filter { $0.category == category }.flatMap(\.leaves)
            )
        }

        let all = QuickCleanup(kind: .everything, findings: safe.flatMap(\.leaves))

        let docker = QuickCleanup(
            kind: .dockerCache,
            findings: scans.findings.leaves.filter { $0.command == .dockerBuildCache && $0.markObstacle == nil }
        )

        return ([all] + categories + [docker]).filter { $0.size > 0 }
    }
}
