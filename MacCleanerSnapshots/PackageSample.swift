import Core
import Foundation

struct PackageSample {
    let title: String
    let group: String
    let version: String
    let size: Int64
    var safety = Safety.review
    var flags: Set<Flag> = []

    var finding: Finding {
        Finding(
            id: "installed.\(title)",
            scanner: .installed,
            group: group,
            title: title,
            summary: title,
            subtitle: version,
            size: size,
            reclaimable: safety == .safe || !flags.isEmpty ? size : nil,
            source: .homebrew,
            flags: flags,
            owner: .tool(title),
            proposal: SafetyProposal(safety, because: title)
        )
    }
}
