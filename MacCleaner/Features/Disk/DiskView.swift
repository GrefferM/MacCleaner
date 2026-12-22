import Core
import SwiftUI

struct DiskView: View {
    @Environment(ScanStore.self) private var store
    let focus: Finding.ID?
    @Binding var selection: Finding.ID?
    @Binding var filter: Safety?
    let onScan: () -> Void

    @AppStorage("disk.grouping") private var grouping = DiskGrouping.category
    @Environment(\.searchQuery) private var search

    private func expanded(_ groups: [FindingGroup]) -> Set<String> {
        guard let focus else { return [] }

        return groups.reduce(into: []) { expanded, group in
            for finding in group.findings {
                if finding.id == focus {
                    expanded.insert(group.id)
                }

                if group.contexts[finding.id]?.contains(where: { $0.id == focus }) == true {
                    expanded.formUnion([group.id, "\(group.id)/\(finding.id)"])
                }

                if finding.children?.contains(where: { $0.id == focus }) == true {
                    expanded.formUnion([group.id, finding.id])
                }
            }
        }
    }

    private func visible(_ groups: [FindingGroup]) -> Set<Finding.ID> {
        Set(groups.flatMap { group in
            group.findings.flatMap { group.contexts[$0.id] ?? [$0] + ($0.children ?? []) }
        }.map(\.id))
    }

    private func count(_ filtered: [FindingGroup]?, of findings: [Finding]) -> LocalizedStringResource {
        if !search.isEmpty {
            let groups = (filtered ?? FindingGroup.byCategory(findings)).compactMap { $0.searched(search) }

            return .diskFindingsFiltered(count: groups.reduce(0) { $0 + $1.count })
        }

        guard let filtered else { return .diskFindingsCount(count: findings.count) }

        return .diskFindingsFiltered(count: filtered.reduce(0) { $0 + $1.count })
    }

    var body: some View {
        let findings = store.findings(for: .disk)

        if findings.isEmpty {
            ScanPlaceholder(
                screen: .disk,
                state: store.states[.disk] ?? .idle,
                nothingMessage: .diskNothingMessage,
                onScan: onScan
            )
        } else {
            let groups = grouping.groups(findings, filter: filter)
            let filtered = filter.map { DiskGrouping.category.groups(findings, filter: $0) }

            let visible = visible(groups)

            VStack(alignment: .leading, spacing: Spacing.large) {
                DiskHeader(
                    findings: findings,
                    volume: store.volume,
                    filtered: filtered,
                    decomposed: store.decomposedCount
                )

                HStack(spacing: Spacing.medium) {
                    Picker(String(localized: .columnCategory), selection: $grouping) {
                        ForEach(DiskGrouping.allCases, id: \.self) { grouping in
                            Text(grouping.title).tag(grouping)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()

                    Spacer()

                    MarkSafeButton(groups: groups)

                    Text(count(filtered, of: findings))
                        .font(.callout)
                        .foregroundStyle(.textTertiary)
                }

                if let filter, groups.isEmpty {
                    EmptyState(
                        symbol: filter.symbol,
                        title: .diskFilterEmpty(level: String(localized: filter.title)),
                        message: Text(.diskFilterEmptyMessage),
                        actionTitle: .filterShowAll
                    ) {
                        self.filter = nil
                    }
                } else {
                    FindingTable(
                        groups: groups,
                        selection: $selection,
                        sortsGroups: grouping == .category,
                        expanded: expanded(groups)
                    )
                    .id([grouping.rawValue, filter.map { "\($0)" } ?? ""])
                }
            }
            .onChange(of: visible) { _, visible in
                if let selection, !visible.contains(selection) {
                    self.selection = nil
                }
            }
        }
    }
}
