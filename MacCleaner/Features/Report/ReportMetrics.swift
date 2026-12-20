import Core
import SwiftUI

struct ReportMetrics: View {
    let rows: [ReportRow]

    private var findings: [Finding] { rows.map(\.finding) }

    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
            MetricView(
                value: rows.count.formatted(),
                caption: .reportMetricFound(count: Set(findings.map(\.scanner)).count)
            )

            MetricView(value: findings.reclaimableBytes.fileSize, caption: .resultReclaimable)

            VStack(alignment: .leading, spacing: Spacing.tight) {
                SafetyDots(counts: findings.safetyCounts)
                    .font(.body)
                    .frame(height: 28)

                Text(.reportMetricSafety)
                    .font(.callout)
                    .foregroundStyle(.textSecondary)
            }
        }
    }
}
