import Core
import Foundation
import Inventory

struct MissingAppFindings: Sendable {
    private struct Trace {
        let identifier: String
        let url: URL
        let place: String
    }

    let files: any FileReading
    let apps: any BundleLookup
    let home: URL

    func collect() async throws -> [Finding] {
        let known = installedNames()
        let traces = LibraryPlace.all.flatMap { place in
            files.children(of: home.appending(path: "Library/\(place.folder)")).compactMap { url in
                place.identifier(of: url).map { Trace(identifier: $0, url: url, place: place.folder) }
            }
        }
        let missing = Dictionary(grouping: traces.filter { !isOwned($0.identifier, known: known) }) {
            BundleIdentifier.organization($0.identifier)
        }
        let sizes = try await files.sizes(of: traces.map(\.url), skippingUnreadable: true)

        return missing.values
            .map { finding($0, sizes: sizes) }
            .sorted { ($0.size ?? 0, $0.title) > ($1.size ?? 0, $1.title) }
    }

    private func installedNames() -> Set<String> {
        Set(AppBundles.all(files: files, home: home).flatMap { app in
            let identifier = AppBundles.info(of: app, files: files)?["CFBundleIdentifier"] as? String

            return BundleIdentifier.words(AppBundles.name(of: app)) + [identifier.map(BundleIdentifier.organization)]
                .compactMap(\.self)
        })
    }

    private func isOwned(_ identifier: String, known: Set<String>) -> Bool {
        known.contains(BundleIdentifier.organization(identifier)) || apps.hasApp(bundleID: identifier)
    }

    private func finding(_ traces: [Trace], sizes: [URL: Int64]) -> Finding {
        let identifier = Dictionary(grouping: traces, by: \.identifier)
            .max { ($0.value.count, $1.key) < ($1.value.count, $0.key) }?.key ?? traces[0].identifier
        let paths = traces.map(\.url).sorted { (sizes[$0] ?? 0) > (sizes[$1] ?? 0) }
        let size = paths.compactMap { sizes[$0] }.reduce(0, +)
        let modified = paths.compactMap(files.modified).max()
        let places = Array(Set(traces.map(\.place))).sorted().formatted(.list(type: .and))
        let identifiers = Array(Set(traces.map(\.identifier))).sorted().formatted(.list(type: .and))
        let changed = modified?.formatted(date: .long, time: .omitted) ?? "—"

        return Finding(
            id: "leftovers.app.\(BundleIdentifier.organization(identifier))",
            scanner: .leftovers,
            group: String(localized: .leftoversAppsGroup),
            title: identifier,
            summary: String(localized: .leftoversAppSummary),
            subtitle: paths.first?.tildePath(home: home),
            paths: paths,
            size: size > 0 ? size : nil,
            reclaimable: size > 0 ? size : nil,
            lastChange: modified,
            status: String(localized: .leftoversStatusRemoved),
            facts: [
                FactSection(
                    .leftoversFactsOrigin,
                    [Fact(.leftoversFactIdentifier, identifiers), Fact(.leftoversFactPlaces, places)]
                ),
                FactSection(
                    .leftoversFactsAmount,
                    [
                        Fact(.leftoversFactSize, (size > 0 ? size : 0).formatted(.byteCount(style: .file))),
                        Fact(.leftoversFactModified, changed),
                    ]
                ),
            ],
            evidence: [
                String(localized: .leftoversEvidenceNoApp(identifier: identifiers)),
                String(localized: .leftoversEvidenceModified(date: changed)),
            ],
            flags: [.ownerMissing],
            owner: .missingApp(identifier),
            removal: .trash,
            proposal: SafetyProposal(.review, because: .leftoversAppSafety)
        )
    }
}
