import Core
import Foundation

public struct CleanupPlanner: Sendable {
    private let files: any FileReading
    private let paths: PathGuard

    public init(files: any FileReading, home: URL = .homeDirectory) {
        self.files = files
        paths = PathGuard(files: files, home: home)
    }

    @concurrent
    public func plan(_ findings: [Finding]) async throws -> CleanupPlan {
        var items: [CleanupItem] = []
        var refusals: [CleanupRefusal] = []

        for finding in findings {
            if let obstacle = obstacle(for: finding) {
                refusals.append(refusal(finding, at: nil, obstacle))

                continue
            }

            for url in finding.paths {
                try Task.checkCancellation()

                do {
                    items.append(try item(finding, at: url))
                } catch let obstacle as CleanupObstacle {
                    refusals.append(refusal(finding, at: url, obstacle))
                }
            }
        }

        return CleanupPlan(items: outermost(items), refusals: refusals)
    }

    private func obstacle(for finding: Finding) -> CleanupObstacle? {
        guard finding.safety != .protected else { return .protected }

        guard case .trash = finding.removal else { return .unsupported }

        return finding.paths.isEmpty ? .noPath : nil
    }

    private func item(_ finding: Finding, at url: URL) throws -> CleanupItem {
        if let obstacle = paths.obstacle(at: url) { throw obstacle }

        guard let identity = files.identity(of: url) else { throw CleanupObstacle.missing }

        return CleanupItem(
            findingID: finding.id,
            title: finding.title,
            url: url.standardizedFileURL,
            size: try size(of: url),
            safety: finding.safety,
            identity: identity
        )
    }

    private func size(of url: URL) throws -> Int64 {
        do {
            return try files.allocatedSize(of: url).bytes
        } catch let error as CancellationError {
            throw error
        } catch {
            throw CleanupObstacle.system(error.localizedDescription)
        }
    }

    private func outermost(_ items: [CleanupItem]) -> [CleanupItem] {
        var seen: Set<[String]> = []

        return items.filter { item in
            !items.contains { item.url.isInside($0.url) } && seen.insert(item.url.components).inserted
        }
    }

    private func refusal(_ finding: Finding, at url: URL?, _ obstacle: CleanupObstacle) -> CleanupRefusal {
        CleanupRefusal(findingID: finding.id, title: finding.title, url: url, obstacle: obstacle)
    }
}
