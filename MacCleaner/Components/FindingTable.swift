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
    @State private var cascade = RowCascade()
    @State var isNarrow = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.searchQuery) private var query
    @Environment(\.findingMarks) private var marks

    private static let headerMark = CGSize(width: 48, height: 28)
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

    var rows: [FindingTableRow] {
        FindingRows(
            groups: sortsGroups ? searchedGroups.byReclaimable : searchedGroups,
            expanded: expanded,
            visibleCounts: cascade.visible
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

                    proxy.scrollTo(selection, anchor: .leading)
                }
                .onChange(of: searchedGroups.map(\.id)) {
                    expandMatches()
                }
        }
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
        let isNested = group.findings.allSatisfy { (group.contexts[$0.id] ?? $0.children) != nil }

        return row.isExpanded || (ids.count == 1 && isNested) ? ids : []
    }

    func toggle(_ row: FindingTableRow) {
        let ids = [row.id] + companions(of: row)
        let from = cascade.visible[row.id] ?? (row.isExpanded ? row.childCount : 0)

        withAnimation(Motion.animation(Motion.standard, reduceMotion: reduceMotion)) {
            if row.isExpanded {
                expanded.subtract(ids)
            } else {
                expanded.formUnion(ids)
            }
        }

        cascade.run(row.id, from: from, to: row.isExpanded ? 0 : row.childCount, isInstant: reduceMotion)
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
