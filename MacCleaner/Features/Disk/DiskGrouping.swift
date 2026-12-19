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

    func groups(_ findings: [Finding]) -> [FindingGroup] {
        switch self {
        case .category: FindingGroup.byCategory(findings)
        case .safety: FindingGroup.bySafety(findings)
        }
    }
}
