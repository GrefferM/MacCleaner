import Core
import SwiftUI

struct MarkAllBox: View {
    let title: String
    let findings: [Finding]

    @Environment(\.findingMarks) private var marks

    var body: some View {
        let ids = findings.bulkMarkable.map(\.id)
        let count = ids.count { marks.marked.contains($0) }

        MarkBox(
            title: title,
            isOn: count > 0 && count == ids.count,
            isMixed: count > 0 && count < ids.count,
            obstacle: ids.isEmpty ? .markNothing : nil
        ) {
            marks.toggleAll(findings)
        }
        .help(ids.isEmpty ? Text(verbatim: "") : Text(.markAllHelp(count: ids.count)))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
