import Core
import SwiftUI

struct BackgroundView: View {
    @Environment(ScanStore.self) private var store
    @Binding var selection: Finding.ID?
    let onScan: () -> Void

    @State private var filter = BackgroundFilter.all

    var body: some View {
        let findings = store.findings(for: .background)

        if findings.isEmpty {
            ScanPlaceholder(
                screen: .background,
                state: store.states[.background] ?? .idle,
                nothingMessage: .backgroundNothingMessage,
                onScan: onScan
            )
        } else {
            let groups = FindingGroup.byGroup(findings.filter(filter.matches))

            VStack(alignment: .leading, spacing: Spacing.large) {
                HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
                    MetricView(value: findings.count.formatted(), caption: .backgroundMetricTotal)
                    MetricView(value: count(.running, in: findings), caption: .backgroundMetricRunning)
                    MetricView(value: count(.missing, in: findings), caption: .backgroundMetricMissing)
                }

                Picker(String(localized: .backgroundFilterAll), selection: $filter) {
                    ForEach(BackgroundFilter.allCases, id: \.self) { filter in
                        Text(filter.title).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()

                if groups.isEmpty {
                    Text(.backgroundFilterEmpty)
                        .foregroundStyle(.textSecondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    FindingTable(
                        groups: groups,
                        selection: $selection,
                        columns: .background,
                        sortsGroups: false,
                        expanded: Set(groups.map(\.id))
                    )
                    .id(groups.map(\.id) + ["\(filter)"])
                }
            }
        }
    }

    private func count(_ filter: BackgroundFilter, in findings: [Finding]) -> String {
        findings.filter(filter.matches).count.formatted()
    }
}

enum BackgroundFilter: CaseIterable {
    case all
    case running
    case missing

    var title: LocalizedStringResource {
        switch self {
        case .all: .backgroundFilterAll
        case .running: .backgroundFilterRunning
        case .missing: .backgroundFilterMissing
        }
    }

    func matches(_ finding: Finding) -> Bool {
        switch self {
        case .all: true
        case .running: finding.state?.isRunning == true
        case .missing: finding.flags.contains(.ownerMissing)
        }
    }
}
