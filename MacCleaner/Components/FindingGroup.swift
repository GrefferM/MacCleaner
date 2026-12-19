import Core
import SwiftUI

struct FindingGroup: Identifiable {
    let id: String
    let title: String
    let color: Color
    var symbol: String?
    let findings: [Finding]

    var size: Int64 { findings.reduce(0) { $0 + ($1.size ?? 0) } }
    var rank: Rank { Rank(reclaimable: reclaimable, size: size) }

    var reclaimable: Int64? {
        let known = findings.compactMap(\.reclaimable)

        return known.isEmpty ? nil : known.reduce(0, +)
    }

    static func byCategory(_ findings: [Finding]) -> [FindingGroup] {
        DiskCategory.allCases.compactMap { category in
            let members = findings.filter { ($0.category ?? .other) == category }

            guard !members.isEmpty else { return nil }

            return FindingGroup(
                id: "group.\(category)",
                title: String(localized: category.title),
                color: category.color,
                findings: members
            )
        }
    }
}

extension Sequence<FindingGroup> {
    var byReclaimable: [FindingGroup] { sorted { $0.rank > $1.rank } }
}
