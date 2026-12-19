import Core
import Foundation
import UniformTypeIdentifiers

struct OtherFindings: Sendable {
    private static let minimum: Int64 = 200_000_000
    private static let installer = UTType("com.apple.installer-package-archive")

    let files: any FileReading
    let home: URL

    private var group: String { String(localized: .otherGroup) }
    private var downloads: URL { home.appending(path: "Downloads") }

    func collect() async throws -> [Finding] {
        let items = try files.largeItems(
            in: home,
            atLeast: Self.minimum,
            excluding: [home.appending(path: "Library")],
            skipping: ["node_modules"]
        )

        return items.map(finding).sorted { ($0.size ?? 0) > ($1.size ?? 0) }
    }

    private func finding(_ item: LargeItem) -> Finding {
        let type = UTType(filenameExtension: item.url.pathExtension)
        let kind = type?.localizedDescription ?? String(localized: .otherKindUnknown)
        let modified = item.modified.map { $0.formatted(date: .abbreviated, time: .omitted) }
        let isInstaller = item.url.isInside(downloads) && Self.isInstaller(type)

        return Finding(
            id: "disk.other.\(item.url.path(percentEncoded: false))",
            scanner: .disk,
            group: group,
            title: item.url.lastPathComponent,
            summary: String(localized: isInstaller ? .otherInstallerSummary(kind: kind) : .otherSummary(kind: kind)),
            subtitle: modified.map { String(localized: .otherSubtitle(kind: kind, date: $0)) } ?? kind,
            category: .other,
            paths: [item.url],
            size: item.size,
            reclaimable: item.size,
            facts: [
                FactSection(.factsOrigin, [Fact(.factKind, kind), Fact(.factModified, modified ?? "—")]),
                FactSection.amount(size: item.size, reclaimable: item.size),
            ],
            proposal: isInstaller
                ? SafetyProposal(.safe, because: .otherInstallerSafety)
                : SafetyProposal(.review, because: .otherSafety)
        )
    }

    private static func isInstaller(_ type: UTType?) -> Bool {
        guard let type else { return false }

        return type.conforms(to: .diskImage) || installer.map { type.conforms(to: $0) } == true
    }
}
