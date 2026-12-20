import Core
import Foundation

struct SettingSample {
    let id: String
    let title: String
    let status: String
    let summary: String
    var load: Load?
    var safety = Safety.safe
    var evidence: [String] = []

    var finding: Finding {
        Finding(
            id: "system.\(id)",
            scanner: .system,
            group: "",
            title: title,
            summary: summary,
            load: load,
            status: status,
            evidence: evidence,
            flags: evidence.isEmpty ? [] : [.runningDespiteDisabled],
            owner: .macOS,
            proposal: SafetyProposal(safety, because: title)
        )
    }
}
