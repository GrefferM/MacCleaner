import Core
import SwiftUI

struct DiskHeader: View {
    let findings: [Finding]
    let volume: VolumeUsage?

    private static let barGap: CGFloat = 14

    private var largest: FindingGroup? { FindingGroup.byCategory(findings).byReclaimable.first }

    var body: some View {
        VStack(alignment: .leading, spacing: Self.barGap) {
            HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
                if let volume {
                    MetricView(
                        value: (volume.total - volume.available).fileSize,
                        caption: .diskMetricUsed(total: volume.total.fileSizeNumber)
                    )
                }

                MetricView(value: findings.reclaimableBytes.fileSize, caption: .resultReclaimable)

                if let largest {
                    MetricView(
                        value: (largest.reclaimable ?? largest.size).fileSize,
                        caption: .diskMetricLargest(category: largest.title)
                    )
                }
            }

            if let volume {
                DiskBar(segments: DiskBar.segments(for: findings), volume: volume, isThin: true)
            }
        }
    }
}
