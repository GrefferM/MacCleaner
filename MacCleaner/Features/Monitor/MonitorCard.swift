import SwiftUI

struct MonitorCard: View {
    let load: LoadStore

    static let size = CGSize(width: 344, height: 344)

    private static let inset: CGFloat = 18
    private static let rows = 8
    private static let rowGap: CGFloat = 6

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            HStack(alignment: .top, spacing: Spacing.regular) {
                MonitorMetric(
                    title: .monitorProcessor,
                    value: percent(load.processor.last),
                    detail: String(localized: .monitorCores(count: ProcessInfo.processInfo.activeProcessorCount))
                ) {
                    Sparkline(values: load.processor, capacity: LoadStore.historyLength)
                        .foregroundStyle(.widgetPrimary)
                }

                MonitorMetric(
                    title: .monitorMemory,
                    value: percent(load.memory?.fraction),
                    detail: load.memory.map {
                        String(localized: .monitorMemoryDetail(used: $0.used.memorySize, total: $0.total.memorySize))
                    } ?? none
                ) {
                    Sparkline(values: load.memoryHistory, capacity: LoadStore.historyLength)
                        .foregroundStyle(.widgetPrimary)
                }

                MonitorMetric(
                    title: .monitorDisk,
                    value: percent(diskFraction),
                    detail: load.volume.map {
                        String(localized: .monitorDiskFree(free: $0.available.fileSize))
                    } ?? none
                ) {
                    LevelBar(value: diskFraction ?? 0, tint: .widgetPrimary, track: .widgetTrack)
                }
            }

            Rectangle()
                .fill(.widgetTrack)
                .frame(height: 1)

            VStack(spacing: Self.rowGap) {
                if load.apps.isEmpty {
                    Text(.monitorMeasuring)
                        .font(.detail)
                        .foregroundStyle(.widgetSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                ForEach(load.apps.prefix(Self.rows)) { MonitorAppRow(app: $0) }
            }

            Spacer(minLength: 0)
        }
        .padding(Self.inset)
        .frame(width: Self.size.width, height: Self.size.height)
        .widgetGlass()
    }

    private var none: String { String(localized: .valueNone) }

    private var diskFraction: Double? {
        guard let volume = load.volume, volume.total > 0 else { return nil }

        return 1 - Double(volume.available) / Double(volume.total)
    }

    private func percent(_ value: Double?) -> String {
        value?.formatted(.percent.precision(.fractionLength(0))) ?? none
    }
}
