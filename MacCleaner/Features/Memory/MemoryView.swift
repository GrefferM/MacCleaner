import Core
import Monitor
import SwiftUI

struct MemoryView: View {
    @Environment(ScanStore.self) private var store
    @Binding var selection: Finding.ID?
    let onScan: () -> Void

    @State private var memory = MemoryState.current()

    private static let interval = Duration.seconds(2)

    var body: some View {
        let findings = store.findings(for: .memory)

        if findings.isEmpty {
            ScanPlaceholder(
                screen: .memory,
                state: store.states[.memory] ?? .idle,
                nothingMessage: .memoryNothingMessage,
                onScan: onScan
            )
        } else {
            let groups = FindingGroup.byGroup(findings)

            VStack(alignment: .leading, spacing: Spacing.large) {
                if let memory {
                    HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
                        MetricView(
                            value: memory.usage.used.memorySize,
                            caption: .memoryMetricUsed(total: memory.usage.total.memorySize)
                        )

                        MetricView(value: memory.swap.memorySize, caption: .memoryMetricSwap)
                    }
                }

                FindingTable(
                    groups: groups,
                    selection: $selection,
                    columns: .memory,
                    sortsGroups: false,
                    expanded: Set(groups.map(\.id))
                )
                .id(groups.map(\.id))
            }
            .task { await store.refresh(.memory) }
            .task {
                while !Task.isCancelled {
                    memory = MemoryState.current()

                    try? await Task.sleep(for: Self.interval)
                }
            }
        }
    }
}
