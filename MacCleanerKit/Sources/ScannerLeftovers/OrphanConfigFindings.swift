import Core
import Foundation
import Inventory

struct OrphanConfigFindings: Sendable {
    private static let containers: Set<String> = [".Trash", ".cache", ".local", ".config", ".ssh", ".gnupg"]
    private static let searchDepth = 3
    private static let minimumWord = 5

    let files: any FileReading
    let home: URL

    func collect(missing: [Finding]) async throws -> [Finding] {
        let known = KnownNames(files: files, home: home)
        let removed = missing.flatMap { finding -> [(word: String, identifier: String)] in
            guard case let .missingApp(identifier) = finding.owner else { return [] }

            return BundleIdentifier.words(identifier).filter { $0.count >= Self.minimumWord }.map { ($0, identifier) }
        }
        let orphans = candidates().filter { !known.owns($0.lastPathComponent) && !hasExecutable($0, depth: 0) }
        let sizes = try await files.sizes(of: orphans, skippingUnreadable: true)

        return orphans.map { url in
            let flat = KnownNames.flat(url.lastPathComponent)
            let app = removed.first { flat.contains($0.word) }

            return finding(url, removedApp: app?.identifier, size: sizes[url])
        }
    }

    private func candidates() -> [URL] {
        let hidden = files.children(of: home, includingHidden: true).filter {
            $0.lastPathComponent.hasPrefix(".") && !Self.containers.contains($0.lastPathComponent)
        }

        return (hidden + files.children(of: home.appending(path: ".config"))).filter(isFolder)
    }

    private func isFolder(_ url: URL) -> Bool {
        (try? files.contents(of: url)) != nil
    }

    private func hasExecutable(_ url: URL, depth: Int) -> Bool {
        files.children(of: url).contains { child in
            files.isExecutable(child) || (depth + 1 < Self.searchDepth && hasExecutable(child, depth: depth + 1))
        }
    }

    private func finding(_ url: URL, removedApp: String?, size: Int64?) -> Finding {
        let modified = files.modified(url)
        let changed = modified?.formatted(date: .long, time: .omitted) ?? "—"
        let reason: String = removedApp.map { String(localized: .leftoversEvidenceRemovedApp(identifier: $0)) }
            ?? String(localized: .leftoversEvidenceNoOwner(name: url.lastPathComponent))

        return Finding(
            id: "leftovers.config.\(url.path(percentEncoded: false))",
            scanner: .leftovers,
            group: String(localized: .leftoversConfigsGroup),
            title: url.lastPathComponent,
            summary: String(localized: .leftoversConfigSummary),
            subtitle: url.tildePath(home: home),
            paths: [url],
            size: size,
            reclaimable: removedApp == nil ? nil : size,
            lastChange: modified,
            status: String(localized: removedApp == nil ? .leftoversStatusNoOwner : .leftoversStatusRemoved),
            facts: [FactSection(.leftoversFactsAmount, [Fact(.leftoversFactModified, changed)])],
            evidence: [reason, String(localized: .leftoversEvidenceModified(date: changed))],
            flags: removedApp == nil ? [] : [.ownerMissing],
            owner: removedApp.map { .missingApp($0) } ?? .unknown,
            removal: .trash,
            proposal: removedApp == nil
                ? SafetyProposal(.protected, because: .leftoversConfigUnknownSafety)
                : SafetyProposal(.review, because: .leftoversConfigRemovedSafety)
        )
    }
}
