import Core
import SwiftUI

struct MarkCell: View {
    let finding: Finding?

    @Environment(\.findingMarks) private var marks

    var body: some View {
        if let finding {
            MarkBox(
                title: finding.title,
                isOn: marks.marked.contains(finding.id),
                obstacle: finding.markObstacle
            ) {
                marks.toggle(finding)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
        }
    }
}
