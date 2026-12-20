import Core
import SwiftUI

struct OverviewMetrics: View {
    @Environment(ScanStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.tight) {
            HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
                if store.isScanning {
                    scanning
                } else {
                    finished
                }
            }

            if !store.isScanning, let unassessed {
                Text(unassessed)
                    .font(.callout)
                    .monospacedDigit()
                    .foregroundStyle(.textTertiary)
            }
        }
    }

    @ViewBuilder private var scanning: some View {
        MetricView(value: store.findings.reclaimableBytes.fileSize, caption: .resultFoundSoFar, isHero: true)
        MetricView(value: progress, caption: .overviewScannersDone)

        if let start = store.scanStart {
            TimelineView(.periodic(from: start, by: 1)) { context in
                MetricView(value: elapsed(since: start, at: context.date), caption: .overviewElapsed)
            }
        }
    }

    @ViewBuilder private var finished: some View {
        MetricView(value: store.findings.reclaimableBytes.fileSize, caption: .resultReclaimable, isHero: true)

        MetricView(
            value: store.findings.leaves.filter { $0.safety == .safe }.reclaimableBytes.fileSize,
            caption: .resultSafe
        )

        if store.state(for: .background).isFinished {
            agents
        } else if store.state(for: .disk).isDone {
            MetricView(value: coverage, caption: .overviewCoverageCaption)
        }
    }

    private var agents: some View {
        let agents = store.findings(for: .background)
        let missing = agents.count { $0.flags.contains(.ownerMissing) }

        return MetricView(
            value: agents.count.formatted(),
            caption: missing > 0 ? .overviewAgentsMissing(missing: missing) : .backgroundMetricTotal
        )
    }

    private var coverage: String {
        String(localized: .overviewCoverageValue(count: store.decomposedCount, total: DiskCategory.allCases.count))
    }

    private var unassessed: String? {
        let disk = store.findings(for: .disk)
        let bytes = disk.unassessedBytes

        guard bytes > 0 else { return nil }

        let sources = Dictionary(grouping: disk.filter { $0.unassessedBytes > 0 }, by: source)
            .mapValues(\.unassessedBytes)
            .sorted { $0.value > $1.value }
            .map(\.key)

        return String(localized: .overviewUnassessed(size: bytes.fileSize, sources: sources.joined(separator: ", ")))
    }

    private var progress: String {
        String(localized: .overviewScannersProgress(finished: store.finishedCount, total: store.scanningIDs.count))
    }

    private func source(of finding: Finding) -> String {
        String(localized: finding.category?.title ?? .categoryOther)
    }

    private func elapsed(since start: Date, at date: Date) -> String {
        Duration.seconds(max(0, date.timeIntervalSince(start)).rounded(.down))
            .formatted(.time(pattern: .minuteSecond))
    }
}
