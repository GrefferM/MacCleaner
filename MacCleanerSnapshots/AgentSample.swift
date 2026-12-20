import Core
import Foundation

struct AgentSample {
    let title: String
    let group: String
    let path: String
    let signer: String
    let state: RunState
    var safety = Safety.review
    var load: Load?

    var finding: Finding {
        Finding(
            id: "background.\(title)",
            scanner: .background,
            group: group,
            title: title,
            summary: title,
            paths: [URL(filePath: path.replacing("~", with: URL.homeDirectory.path(percentEncoded: false)))],
            load: load,
            signer: signer,
            state: state,
            proposal: SafetyProposal(safety, because: title)
        )
    }
}
