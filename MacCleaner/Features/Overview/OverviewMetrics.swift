import SwiftUI

struct OverviewMetrics: View {
    @Environment(ScanStore.self) private var store

    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
            if store.isScanning {
                MetricView(value: store.findings.reclaimableBytes.fileSize, caption: .resultFoundSoFar, isHero: true)
                MetricView(value: progress, caption: .overviewScannersDone)

                if let start = store.scanStart {
                    TimelineView(.periodic(from: start, by: 1)) { context in
                        MetricView(value: elapsed(since: start, at: context.date), caption: .overviewElapsed)
                    }
                }
            } else {
                MetricView(value: store.findings.reclaimableBytes.fileSize, caption: .resultReclaimable, isHero: true)

                MetricView(
                    value: store.findings.leaves.filter { $0.safety == .safe }.reclaimableBytes.fileSize,
                    caption: .resultSafe
                )

                if store.findings.unassessedBytes > 0 {
                    MetricView(value: store.findings.unassessedBytes.fileSize, caption: .resultUnassessed)
                }
            }
        }
    }

    private var progress: String {
        String(localized: .overviewScannersProgress(finished: store.finishedCount, total: store.scanningIDs.count))
    }

    private func elapsed(since start: Date, at date: Date) -> String {
        Duration.seconds(max(0, date.timeIntervalSince(start)).rounded(.down))
            .formatted(.time(pattern: .minuteSecond))
    }
}
