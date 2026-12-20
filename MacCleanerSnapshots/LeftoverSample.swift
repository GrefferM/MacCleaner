import Core
import Foundation

struct LeftoverSample {
    let title: String
    let group: String
    let path: String
    let status: String
    let size: Int64?
    var safety = Safety.review

    var finding: Finding {
        Finding(
            id: "leftovers.\(title)",
            scanner: .leftovers,
            group: group,
            title: title,
            summary: title,
            subtitle: path,
            size: size,
            reclaimable: safety == .protected ? nil : size,
            status: status,
            evidence: [title],
            flags: [.ownerMissing],
            owner: .missingApp(title),
            proposal: SafetyProposal(safety, because: title)
        )
    }
}
