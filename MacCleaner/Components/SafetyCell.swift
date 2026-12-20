import Core
import SwiftUI

struct SafetyCell: View {
    let row: FindingTableRow

    var body: some View {
        Group {
            if case let .finding(finding) = row.content {
                SafetyBadge(safety: finding.safety)
                    .help(finding.safetyReason)
            } else {
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
