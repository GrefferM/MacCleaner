import Core
import SwiftUI

struct FindingTable: View {
    enum Columns {
        case disk
        case background
        case installed
        case leftovers
    }

    let groups: [FindingGroup]
    var columns = Columns.disk
    @Binding var selection: String?
    let sortsGroups: Bool

    @State private var expanded: Set<String> = []
    @State private var visibleCounts: [String: Int] = [:]
    @State private var reveals: [String: Task<Void, Never>] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.searchQuery) private var query

    private static let waveLimit = 12

    init(
        groups: [FindingGroup],
        selection: Binding<String?>,
        columns: Columns = .disk,
        sortsGroups: Bool = true,
        expanded: Set<String> = []
    ) {
        self.groups = groups
        self.columns = columns
        _selection = selection
        self.sortsGroups = sortsGroups
        _expanded = State(initialValue: expanded)
    }

    private var searchedGroups: [FindingGroup] { groups.compactMap { $0.searched(query) } }

    private var rows: [FindingTableRow] {
        let groups = sortsGroups ? searchedGroups.byReclaimable : searchedGroups

        return groups.enumerated().flatMap { index, group in
            let findings = group.findings.byReclaimable

            let header = FindingTableRow(
                id: group.id,
                content: .group(group),
                depth: 0,
                isLast: index == groups.count - 1,
                continuing: [],
                childCount: findings.count,
                isExpanded: isOpen(group.id, findings.count)
            )

            return [header] + children(findings, of: header, in: group)
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            table
                .overlay {
                    if !query.isEmpty, searchedGroups.isEmpty {
                        ContentUnavailableView.search(text: query)
                    }
                }
                .onAppear {
                    expandMatches()

                    guard let selection else { return }

                    proxy.scrollTo(selection, anchor: .center)
                }
                .onChange(of: searchedGroups.map(\.id)) {
                    expandMatches()
                }
        }
    }

    @ViewBuilder private var table: some View {
        switch columns {
        case .disk: diskTable
        case .background: backgroundTable
        case .installed: installedTable
        case .leftovers: leftoversTable
        }
    }

    private var backgroundTable: some View {
        Table(rows, selection: $selection) {
            TableColumn(String(localized: .columnLabel)) { row in
                FindingName(row: row)
                    .rowToggle(row, action: toggle)
            }
            .width(min: 160, ideal: 220)

            TableColumn(String(localized: .columnSigner)) { row in
                DetailText(text: row.finding?.signer?.replacing(#/\s\([A-Z0-9]{10}\)$/#, with: ""))
                    .rowToggle(row, action: toggle)
            }
            .width(100)

            TableColumn(String(localized: .columnState)) { row in
                StateText(finding: row.finding)
                    .rowToggle(row, action: toggle)
            }
            .width(84)

            TableColumn(String(localized: .columnSafety)) { row in
                SafetyCell(row: row)
                    .rowToggle(row, action: toggle)
            }
            .width(104)
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private var installedTable: some View {
        Table(rows, selection: $selection) {
            TableColumn(String(localized: .columnName)) { row in
                FindingName(row: row)
                    .rowToggle(row, action: toggle)
            }
            .width(min: 160, ideal: 240)

            TableColumn(String(localized: .columnSource)) { row in
                Group {
                    if let source = row.finding?.source {
                        SourceChip(source: source)
                    } else {
                        Color.clear
                    }
                }
                .rowToggle(row, action: toggle)
            }
            .width(118)

            TableColumn(String(localized: .columnSize)) { row in
                SizeText(bytes: row.size, isBlank: row.isSizeBlank)
                    .rowToggle(row, action: toggle)
            }
            .width(84)

            TableColumn(String(localized: .columnSafety)) { row in
                SafetyCell(row: row)
                    .rowToggle(row, action: toggle)
            }
            .width(104)
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private var leftoversTable: some View {
        Table(rows, selection: $selection) {
            TableColumn(String(localized: .columnName)) { row in
                FindingName(row: row)
                    .rowToggle(row, action: toggle)
            }
            .width(min: 160, ideal: 240)

            TableColumn(String(localized: .columnApp)) { row in
                DetailText(text: row.finding?.status)
                    .rowToggle(row, action: toggle)
            }
            .width(104)

            TableColumn(String(localized: .columnSize)) { row in
                SizeText(bytes: row.size, isBlank: row.isSizeBlank)
                    .rowToggle(row, action: toggle)
            }
            .width(84)

            TableColumn(String(localized: .columnSafety)) { row in
                SafetyCell(row: row)
                    .rowToggle(row, action: toggle)
            }
            .width(104)
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private var diskTable: some View {
        Table(rows, selection: $selection) {
            TableColumn(String(localized: .columnName)) { row in
                FindingName(row: row)
                    .rowToggle(row, action: toggle)
            }
            .width(min: 160, ideal: 220)

            TableColumn(String(localized: .columnSize)) { row in
                SizeText(bytes: row.size, isBlank: row.isSizeBlank)
                    .rowToggle(row, action: toggle)
            }
            .width(84)

            TableColumn(String(localized: .columnReclaimable)) { row in
                SizeText(bytes: row.reclaimable, isMuted: row.isContext)
                    .help(row.reclaimableHelp)
                    .rowToggle(row, action: toggle)
            }
            .width(112)

            TableColumn(String(localized: .columnSafety)) { row in
                SafetyCell(row: row)
                    .rowToggle(row, action: toggle)
            }
            .width(104)
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private func expandMatches() {
        guard !query.isEmpty else { return }

        expanded.formUnion(searchedGroups.flatMap { [$0.id] + $0.findings.filter { $0.children != nil }.map(\.id) })
    }

    private func isOpen(_ id: String, _ childCount: Int) -> Bool {
        childCount > 0 && expanded.contains(id)
    }

    private func children(
        _ findings: [Finding],
        of parent: FindingTableRow,
        in group: FindingGroup? = nil
    ) -> [FindingTableRow] {
        let visible = visibleCounts[parent.id] ?? (parent.isExpanded ? parent.childCount : 0)
        let shown = Array(findings.prefix(visible))
        let continuing = parent.depth == 0 ? [] : parent.continuing + [!parent.isLast]

        return shown.enumerated().flatMap { index, finding in
            let context = group?.contexts[finding.id]
            let nested = (context ?? finding.children ?? []).byReclaimable
            let isContext = context != nil

            let id = isContext ? "\(parent.id)/\(finding.id)" : finding.id

            let child = FindingTableRow(
                id: id,
                content: isContext ? .context(finding, nested) : .finding(finding),
                depth: parent.depth + 1,
                isLast: index == shown.count - 1,
                continuing: continuing,
                childCount: nested.count,
                isExpanded: isOpen(id, nested.count)
            )

            return [child] + children(nested, of: child)
        }
    }

    private func companions(of row: FindingTableRow) -> [String] {
        guard case let .group(group) = row.content else { return [] }

        let ids = group.findings.map { group.contexts[$0.id] == nil ? $0.id : "\(group.id)/\($0.id)" }

        guard row.isExpanded else {
            guard ids.count == 1, let only = group.findings.first,
                (group.contexts[only.id] ?? only.children) != nil
            else { return [] }

            return ids
        }

        return ids
    }

    private func toggle(_ row: FindingTableRow) {
        let id = row.id
        let from = visibleCounts[id] ?? (row.isExpanded ? row.childCount : 0)
        let target = row.isExpanded ? 0 : row.childCount
        let companions = companions(of: row)

        reveals[id]?.cancel()

        withAnimation(Motion.animation(Motion.standard, reduceMotion: reduceMotion)) {
            if row.isExpanded {
                expanded.subtract([id] + companions)
            } else {
                expanded.formUnion([id] + companions)
            }
        }

        guard !reduceMotion else {
            visibleCounts[id] = nil

            return
        }

        visibleCounts[id] = from
        reveals[id] = Task { await cascade(id, from: from, to: target) }
    }

    private func cascade(_ id: String, from: Int, to target: Int) async {
        let step = target > from ? 1 : -1
        let interval = step > 0 ? Motion.stagger : Motion.staggerOut
        var visible = step < 0 ? min(from, Self.waveLimit) : from

        visibleCounts[id] = visible

        while visible != target {
            try? await Task.sleep(for: interval)

            guard !Task.isCancelled else { return }

            visible = step > 0 && visible + 1 >= Self.waveLimit ? target : visible + step

            withAnimation(Motion.quick) {
                visibleCounts[id] = visible
            }
        }

        visibleCounts[id] = nil
        reveals[id] = nil
    }
}

#Preview("Light") {
    FindingTable(groups: PreviewData.groups, selection: .constant(nil))
        .frame(width: 800, height: 300)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    FindingTable(groups: PreviewData.groups, selection: .constant(nil))
        .frame(width: 800, height: 300)
        .preferredColorScheme(.dark)
}
