import Core
import SwiftUI

struct UnassessedNote: View {
    let findings: [Finding]

    private var sources: String {
        Dictionary(grouping: findings.filter { $0.unassessedBytes > 0 }) { finding in
            String(localized: finding.category?.title ?? .categoryOther)
        }
        .mapValues(\.unassessedBytes)
        .sorted { $0.value > $1.value }
        .map(\.key)
        .joined(separator: ", ")
    }

    var body: some View {
        if findings.unassessedBytes > 0 {
            Text(.overviewUnassessed(size: findings.unassessedBytes.fileSize, sources: sources))
                .font(.callout)
                .monospacedDigit()
                .foregroundStyle(.textTertiary)
        }
    }
}
