import Core
import Foundation

extension Finding {
    static func sample(_ paths: [URL], _ safety: Safety = .safe, removal: Removal = .trash) -> Finding {
        Finding(
            id: paths.first?.lastPathComponent ?? "empty",
            scanner: .disk,
            group: "Sample",
            title: "Sample",
            summary: "Sample",
            paths: paths,
            removal: removal,
            proposal: SafetyProposal(safety, because: "Sample")
        )
    }
}
