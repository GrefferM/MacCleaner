import Core
import Foundation

struct ToolRow {
    let title: String
    let group: LocalizedStringResource
    let source: Source
    let summary: LocalizedStringResource
    let proposal: SafetyProposal
    let removal: Removal

    func finding(_ url: URL, size: Int64?, isStale: Bool = false, usage: [Fact] = []) -> Finding {
        let reclaimable = isStale ? size : nil

        return Finding(
            id: "installed.tool.\(url.path(percentEncoded: false))",
            scanner: .installed,
            group: String(localized: group),
            title: title,
            summary: String(localized: summary),
            paths: [url],
            size: size,
            reclaimable: reclaimable,
            source: source,
            facts: [
                FactSection(.installedFactsUsage, usage),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ],
            flags: isStale ? [.unused] : [],
            owner: .tool(title),
            removal: removal,
            proposal: proposal
        )
    }
}
