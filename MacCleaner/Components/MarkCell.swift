import Core
import SwiftUI

struct MarkCell: View {
    let row: FindingTableRow

    @Environment(\.findingMarks) private var marks

    var body: some View {
        if let bulk = row.bulk {
            MarkAllBox(title: row.title, findings: bulk)
        } else if let finding = row.finding {
            MarkBox(
                title: finding.title,
                isOn: marks.marked.contains(finding.id),
                obstacle: finding.markObstacle
            ) {
                marks.toggle(finding)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
