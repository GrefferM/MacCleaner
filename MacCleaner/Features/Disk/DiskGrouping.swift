import Core
import Foundation

enum DiskGrouping: String, CaseIterable {
    case category
    case safety

    var title: LocalizedStringResource {
        switch self {
        case .category: .columnCategory
        case .safety: .columnSafety
        }
    }

    func groups(_ findings: [Finding], filter: Safety? = nil) -> [FindingGroup] {
        switch self {
        case .category:
            guard let filter else { return FindingGroup.byCategory(findings) }

            let matched = FindingGroup.matching(findings, filter)

            return FindingGroup.byCategory(matched.findings, contexts: matched.contexts)
        case .safety:
            return FindingGroup.bySafety(findings, levels: filter.map { [$0] } ?? Safety.allCases)
        }
    }
}
