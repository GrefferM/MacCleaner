import Core
import SwiftUI

struct FindingGroup: Identifiable {
    let id: String
    let title: String
    let color: Color
    var symbol: String?
    let findings: [Finding]
    var contexts: [Finding.ID: [Finding]] = [:]
    var showsSize = true

    var size: Int64 { findings.reduce(0) { $0 + ($1.size ?? 0) } }
    var count: Int { findings.reduce(0) { $0 + (contexts[$1.id]?.count ?? 1) } }
    var rank: Rank { Rank(reclaimable: reclaimable, size: size) }

    var reclaimable: Int64? {
        let known = findings.flatMap { contexts[$0.id] ?? [$0] }.compactMap(\.reclaimable)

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

    static func bySafety(_ findings: [Finding]) -> [FindingGroup] {
        Safety.allCases.compactMap { level in
            var members: [Finding] = []
            var contexts: [Finding.ID: [Finding]] = [:]

            for finding in findings {
                guard let children = finding.children else {
                    if finding.safety == level {
                        members.append(finding)
                    }

                    continue
                }

                let matching = children.filter { $0.safety == level }

                if !matching.isEmpty {
                    members.append(finding)
                    contexts[finding.id] = matching
                }
            }

            guard !members.isEmpty else { return nil }

            return FindingGroup(
                id: "group.safety.\(level)",
                title: String(localized: level.title),
                color: level.tint,
                symbol: level.symbol,
                findings: members,
                contexts: contexts,
                showsSize: false
            )
        }
    }
}

extension Sequence<FindingGroup> {
    var byReclaimable: [FindingGroup] { sorted { $0.rank > $1.rank } }
}
