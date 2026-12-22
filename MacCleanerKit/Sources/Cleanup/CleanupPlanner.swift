import Core
import Foundation

struct CleanupPlanner: Sendable {
    private let files: any FileReading
    private let paths: PathGuard

    init(files: any FileReading, home: URL) {
        self.files = files
        paths = PathGuard(files: files, home: home)
    }

    @concurrent
    func plan(_ findings: [Finding]) async throws -> CleanupPlan {
        var items: [CleanupItem] = []
        var refusals: [CleanupRefusal] = []

        for finding in findings {
            if let obstacle = obstacle(for: finding) {
                refusals.append(refusal(finding, at: nil, obstacle))

                continue
            }

            if case let .command(command) = finding.removal {
                items.append(CleanupItem(finding: finding, target: .command(command), size: finding.reclaimable ?? 0))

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

        return switch finding.removal {
        case .command: nil
        case .trash: finding.paths.isEmpty ? .noPath : nil
        case .unsupported, .tool, .blocked, .parts: .unsupported
        }
    }

    private func item(_ finding: Finding, at url: URL) throws -> CleanupItem {
        if let obstacle = paths.obstacle(at: url) { throw obstacle }

        guard let identity = files.identity(of: url) else { throw CleanupObstacle.missing }

        return CleanupItem(
            finding: finding,
            target: .file(url.standardizedFileURL, identity),
            size: try size(of: url)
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
        let urls = items.compactMap(\.url)
        var seen: Set<CleanupItem.ID> = []

        return items.filter { item in
            let isNested = item.url.map { url in urls.contains(where: url.isInside) } ?? false

            return !isNested && seen.insert(item.id).inserted
        }
    }

    private func refusal(_ finding: Finding, at url: URL?, _ obstacle: CleanupObstacle) -> CleanupRefusal {
        let size = finding.paths.count > 1 ? nil : finding.size

        return CleanupRefusal(findingID: finding.id, title: finding.title, url: url, size: size, obstacle: obstacle)
    }
}
