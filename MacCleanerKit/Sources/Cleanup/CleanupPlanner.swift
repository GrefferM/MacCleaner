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
                items.append(CleanupItem(finding: finding, target: .command(command), size: finding.removableBytes))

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

            for attachment in finding.attachments {
                try Task.checkCancellation()

                do {
                    items.append(try item(finding, attachment: attachment))
                } catch CleanupObstacle.missing {
                    continue
                } catch let obstacle as CleanupObstacle {
                    refusals.append(refusal(finding, at: attachment.url, obstacle))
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
        case .unsupported, .blocked, .parts: .unsupported
        }
    }

    private func item(_ finding: Finding, at url: URL) throws -> CleanupItem {
        let (target, size) = try target(at: url)

        return CleanupItem(finding: finding, target: target, size: size)
    }

    private func item(_ finding: Finding, attachment: AttachedItem) throws -> CleanupItem {
        let app = finding.paths.first?.standardizedFileURL
        let (target, size) = try target(at: attachment.url, after: app)

        return CleanupItem(
            finding: finding,
            attachment: attachment,
            target: target,
            size: app?.isInside(attachment.url) == true ? 0 : size,
            requires: app?.path(percentEncoded: false)
        )
    }

    private func target(at url: URL, after app: URL? = nil) throws -> (CleanupTarget, Int64) {
        if let obstacle = paths.obstacle(at: url, after: app) { throw obstacle }

        guard let identity = files.identity(of: url) else { throw CleanupObstacle.missing }

        return (.file(url.standardizedFileURL, identity), try size(of: url))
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
        let urls = items.filter { !$0.isEmptied }.compactMap(\.url)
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
