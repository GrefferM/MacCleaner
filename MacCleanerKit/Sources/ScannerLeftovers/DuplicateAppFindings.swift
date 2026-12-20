import Core
import Foundation

struct DuplicateAppFindings: Sendable {
    private struct Copy {
        let url: URL
        let bundleID: String
        let version: String
        let modified: Date
    }

    let files: any FileReading
    let home: URL

    func collect() async throws -> [Finding] {
        let copies = AppBundles.all(files: files, home: home)
            .filter { files.resolved($0).components == $0.components }
            .compactMap(copy)
        let extra = Dictionary(grouping: copies, by: \.bundleID).values
            .filter { $0.count > 1 }
            .flatMap { group in
                let sorted = group.sorted(by: isNewer)

                return sorted.dropFirst().map { (copy: $0, kept: sorted[0]) }
            }
        let sizes = try await files.sizes(of: extra.map(\.copy.url), skippingUnreadable: true)

        return extra.map { finding($0.copy, kept: $0.kept, size: sizes[$0.copy.url]) }
    }

    private func copy(_ url: URL) -> Copy? {
        let info = AppBundles.info(of: url, files: files)

        guard let bundleID = info?["CFBundleIdentifier"] as? String else { return nil }

        return Copy(
            url: url,
            bundleID: bundleID,
            version: info?["CFBundleShortVersionString"] as? String ?? "",
            modified: files.modified(url) ?? .distantPast
        )
    }

    private func isNewer(_ lhs: Copy, _ rhs: Copy) -> Bool {
        let order = lhs.version.compare(rhs.version, options: .numeric)

        return order == .orderedSame ? lhs.modified > rhs.modified : order == .orderedDescending
    }

    private func finding(_ copy: Copy, kept: Copy, size: Int64?) -> Finding {
        let name = AppBundles.name(of: copy.url)
        let other = kept.url.tildePath(home: home)

        return Finding(
            id: "leftovers.duplicate.\(copy.url.path(percentEncoded: false))",
            scanner: .leftovers,
            group: String(localized: .leftoversDuplicatesGroup),
            title: name,
            summary: String(localized: .leftoversDuplicateSummary(name: name)),
            subtitle: copy.url.tildePath(home: home),
            paths: [copy.url],
            size: size,
            reclaimable: size,
            status: String(localized: .leftoversStatusNewerCopy),
            facts: [
                FactSection(
                    .leftoversFactsOrigin,
                    [Fact(.leftoversFactVersion, copy.version), Fact(.leftoversFactOtherCopy, other)]
                ),
            ],
            evidence: [String(localized: .leftoversEvidenceOtherCopy(path: other, version: kept.version))],
            owner: .apps([Owner.App(name: name, bundleID: copy.bundleID)]),
            proposal: SafetyProposal(.review, because: .leftoversDuplicateSafety)
        )
    }
}
