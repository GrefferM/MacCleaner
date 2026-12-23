import Core
import SwiftUI

struct FindingTable: View {
    enum Columns {
        case disk
        case background
        case installed
        case leftovers
        case memory
    }

    let groups: [FindingGroup]
    var columns = Columns.disk
    @Binding var selection: String?
    let sortsGroups: Bool

    @State private var expanded: Set<String> = []
    @State private var visibleCounts: [String: Int] = [:]
    @State private var isNarrow = false
    @State private var reveals: [String: Task<Void, Never>] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.searchQuery) private var query
    @Environment(\.findingMarks) private var marks

    private static let headerMark = CGSize(width: 48, height: 28)
    private static let waveLimit = 12
    nonisolated private static let narrowWidth: CGFloat = 605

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

    private var markable: [Finding] {
        searchedGroups.flatMap { group in group.findings.flatMap { group.contexts[$0.id] ?? [$0] } }
    }

    private var rows: [FindingTableRow] {
        FindingRows(
            groups: sortsGroups ? searchedGroups.byReclaimable : searchedGroups,
            expanded: expanded,
            visibleCounts: visibleCounts
        ).all
    }

    var body: some View {
        ScrollViewReader { proxy in
            table
                .onGeometryChange(for: Bool.self) { proxy in
                    proxy.size.width < Self.narrowWidth
                } action: { isNarrow in
                    self.isNarrow = isNarrow
                }
                .overlay(alignment: .topLeading) {
                    if columns != .memory, !searchedGroups.isEmpty {
                        MarkAllBox(title: String(localized: .markAll), findings: markable)
                            .frame(width: Self.headerMark.width, height: Self.headerMark.height)
                    }
                }
                .onKeyPress(.space) { toggleMark() }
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
        case .memory: memoryTable
        }
    }

    private var markColumn: some TableColumnContent<FindingTableRow, Never> {
        TableColumn(Text(verbatim: "")) { row in
            MarkCell(row: row)
        }
        .width(16)
    }

    private var sizeColumn: some TableColumnContent<FindingTableRow, Never> {
        TableColumn(String(localized: .columnSize)) { row in
            SizeText(bytes: row.size, isBlank: row.isSizeBlank)
                .rowToggle(row, action: toggle)
        }
        .width(84)
    }

    private var safetyColumn: some TableColumnContent<FindingTableRow, Never> {
        TableColumn(String(localized: .columnSafety)) { row in
            SafetyCell(row: row)
                .rowToggle(row, action: toggle)
        }
        .width(104)
    }

    private func nameColumn(
        _ title: LocalizedStringResource,
        min: CGFloat,
        ideal: CGFloat
    ) -> some TableColumnContent<FindingTableRow, Never> {
        TableColumn(String(localized: title)) { row in
            FindingName(row: row)
                .rowToggle(row, action: toggle)
        }
        .width(min: min, ideal: ideal)
    }

    private var backgroundTable: some View {
        Table(rows, selection: $selection) {
            markColumn

            nameColumn(.columnLabel, min: 160, ideal: 220)

            if !isNarrow {
                TableColumn(String(localized: .columnSigner)) { row in
                    DetailText(text: row.finding?.signer?.replacing(#/\s\([A-Z0-9]{10}\)$/#, with: ""))
                        .rowToggle(row, action: toggle)
                }
                .width(100)
            }

            TableColumn(String(localized: .columnState)) { row in
                StateText(finding: row.finding)
                    .rowToggle(row, action: toggle)
            }
            .width(84)

            safetyColumn
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private var installedTable: some View {
        Table(rows, selection: $selection) {
            markColumn

            nameColumn(.columnName, min: 150, ideal: 208)

            if !isNarrow {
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
            }

            sizeColumn

            safetyColumn
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private var leftoversTable: some View {
        Table(rows, selection: $selection) {
            markColumn

            nameColumn(.columnName, min: 150, ideal: 208)

            if !isNarrow {
                TableColumn(String(localized: .columnApp)) { row in
                    DetailText(text: row.finding?.status)
                        .rowToggle(row, action: toggle)
                }
                .width(104)
            }

            sizeColumn

            safetyColumn
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private var memoryTable: some View {
        Table(rows, selection: $selection) {
            nameColumn(.columnName, min: 160, ideal: 240)

            if !isNarrow {
                TableColumn(String(localized: .columnProcesses)) { row in
                    DetailText(text: row.finding?.status)
                        .rowToggle(row, action: toggle)
                }
                .width(84)
            }

            TableColumn(String(localized: .columnMemory)) { row in
                Text(row.memory.memorySize)
                    .monospacedDigit()
                    .tone(.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .rowToggle(row, action: toggle)
            }
            .width(96)

            safetyColumn
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private var diskTable: some View {
        Table(rows, selection: $selection) {
            markColumn

            nameColumn(.columnName, min: 160, ideal: 220)

            if !isNarrow {
                sizeColumn
            }

            TableColumn(String(localized: .columnReclaimable)) { row in
                SizeText(bytes: row.reclaimable, isMuted: row.isContext)
                    .help(row.reclaimableHelp)
                    .rowToggle(row, action: toggle)
            }
            .width(112)

            safetyColumn
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private func toggleMark() -> KeyPress.Result {
        guard columns != .memory,
            let finding = rows.first(where: { $0.id == selection })?.finding
        else { return .ignored }

        marks.toggle(finding)

        return .handled
    }

    private func expandMatches() {
        guard !query.isEmpty else { return }

        expanded.formUnion(searchedGroups.flatMap { [$0.id] + $0.findings.filter { $0.children != nil }.map(\.id) })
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
