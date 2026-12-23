import Core
import Foundation
import Inventory

struct BrokenLinkFindings: Sendable {
    let files: any FileReading
    let home: URL

    func collect() -> [Finding] {
        let folders = CommandPlaces.all(files: files, home: home)
            + [URL(filePath: "/Applications"), home.appending(path: "Applications")]

        let direct = folders.flatMap { files.children(of: $0) }
        let nested = AppBundles.all(files: files, home: home).filter { !direct.contains($0) }
        let emptied = AppFolder(files: files, home: home).leftovers()

        return (direct + nested)
            .filter { link in !emptied.contains(where: link.isInside) }
            .compactMap { link in
                files.linkDestination(link).flatMap { files.exists($0) ? nil : finding(link, target: $0) }
            }
    }

    private func finding(_ link: URL, target: URL) -> Finding {
        let from = link.tildePath(home: home)
        let destination = target.tildePath(home: home)

        return Finding(
            id: "leftovers.link.\(link.path(percentEncoded: false))",
            scanner: .leftovers,
            group: String(localized: .leftoversLinksGroup),
            title: link.lastPathComponent,
            summary: String(localized: .leftoversLinkSummary),
            subtitle: "\(from) → \(destination)",
            paths: [link],
            status: String(localized: .leftoversStatusNoTarget),
            facts: [
                FactSection(
                    .leftoversFactsOrigin,
                    [Fact(.leftoversFactLink, from), Fact(.leftoversFactTarget, destination)]
                ),
            ],
            evidence: [String(localized: .leftoversEvidenceNoTarget(target: destination))],
            flags: [.ownerMissing],
            owner: AppBundles.enclosing(target).map { .missingApp(AppBundles.name(of: $0)) },
            removal: .trash,
            proposal: SafetyProposal(.safe, because: .leftoversLinkSafety)
        )
    }
}
