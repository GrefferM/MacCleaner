import Core
import SwiftUI

struct FindingTableRow: Identifiable {
    enum Content {
        case group(FindingGroup)
        case finding(Finding)
        case context(Finding, [Finding])
    }

    let id: String
    let content: Content
    let depth: Int
    let isLast: Bool
    let continuing: [Bool]
    let childCount: Int
    let isExpanded: Bool

    var title: String {
        switch content {
        case let .group(group): group.title
        case let .finding(finding), let .context(finding, _): finding.title
        }
    }

    var isExpandable: Bool { childCount > 0 }

    var finding: Finding? {
        guard case let .finding(finding) = content else { return nil }

        return finding
    }

    var isContext: Bool {
        guard case .context = content else { return false }

        return true
    }

    var isToggleable: Bool { isExpandable }

    var isSizeBlank: Bool {
        switch content {
        case let .group(group): !group.showsSize
        case .context: true
        case .finding: false
        }
    }

    var size: Int64? {
        switch content {
        case let .group(group): group.size
        case let .finding(finding): finding.size
        case .context: nil
        }
    }

    var memory: Int64 {
        switch content {
        case let .group(group): group.findings.memoryBytes
        case let .finding(finding), let .context(finding, _): finding.load?.memoryBytes ?? 0
        }
    }

    var reclaimable: Int64? {
        switch content {
        case let .group(group):
            group.reclaimable
        case let .finding(finding):
            finding.reclaimable
        case let .context(_, children):
            children.compactMap(\.reclaimable).reduce(0, +)
        }
    }

    var reclaimableHelp: String {
        guard case let .finding(finding) = content, finding.reclaimable == nil else { return "" }

        return finding.summary
    }
}
