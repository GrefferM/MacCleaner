import Core
import SwiftUI

struct DiskHeader: View {
    let findings: [Finding]
    let volume: VolumeUsage?
    var filtered: [FindingGroup]?
    var decomposed: Int?

    private static let barGap: CGFloat = 14

    private var largest: FindingGroup? { (filtered ?? FindingGroup.byCategory(findings)).byReclaimable.first }

    private var reclaimable: Int64 {
        guard let filtered else { return findings.reclaimableBytes }

        return filtered.reduce(0) { $0 + ($1.reclaimable ?? 0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Self.barGap) {
            HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
                if let volume {
                    MetricView(
                        value: (volume.total - volume.available).fileSize,
                        caption: .diskMetricUsed(total: volume.total.fileSizeNumber)
                    )
                }

                MetricView(
                    value: reclaimable.fileSize,
                    caption: filtered == nil ? .resultReclaimable : .diskMetricReclaimableFiltered
                )

                if let largest {
                    MetricView(
                        value: (largest.reclaimable ?? largest.size).fileSize,
                        caption: filtered == nil
                            ? .diskMetricLargest(category: largest.title)
                            : .diskMetricLargestFiltered(category: largest.title)
                    )
                }
            }

            if let volume {
                DiskBar(segments: DiskBar.segments(for: findings), volume: volume, decomposed: decomposed, isThin: true)
            }
        }
    }
}
