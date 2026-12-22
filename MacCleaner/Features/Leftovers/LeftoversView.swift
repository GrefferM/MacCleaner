import Core
import SwiftUI

struct LeftoversView: View {
    @Environment(ScanStore.self) private var store
    @Binding var selection: Finding.ID?
    let onScan: () -> Void

    var body: some View {
        let findings = store.findings(for: .leftovers)

        if findings.isEmpty {
            ScanPlaceholder(
                screen: .leftovers,
                state: store.states[.leftovers] ?? .idle,
                nothingMessage: .leftoversNothingMessage,
                onScan: onScan
            )
        } else {
            let groups = FindingGroup.byGroup(findings)

            VStack(alignment: .leading, spacing: Spacing.large) {
                HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
                    MetricView(value: findings.count.formatted(), caption: .leftoversMetricTotal)
                    MetricView(value: findings.reclaimableBytes.fileSize, caption: .leftoversMetricReclaimable)
                    MetricView(value: removedApps(in: findings).formatted(), caption: .leftoversMetricRemoved)

                    Spacer()

                    MarkSafeButton(groups: groups)
                }

                FindingTable(
                    groups: groups,
                    selection: $selection,
                    columns: .leftovers,
                    sortsGroups: false,
                    expanded: Set(groups.filter { $0.findings.contains { $0.safety != .protected } }.map(\.id))
                )
                .id(groups.map(\.id))
            }
        }
    }

    private func removedApps(in findings: [Finding]) -> Int {
        Set(findings.compactMap { finding -> String? in
            guard case let .missingApp(name) = finding.owner else { return nil }

            return name
        }).count
    }
}
