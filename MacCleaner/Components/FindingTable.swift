import Core
import SwiftUI

struct FindingTable: View {
    let groups: [FindingGroup]
    @Binding var selection: String?
    let sortsGroups: Bool

    @State private var expanded: Set<String> = []
    @State private var visibleCounts: [String: Int] = [:]
    @State private var reveals: [String: Task<Void, Never>] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let waveLimit = 12

    init(groups: [FindingGroup], selection: Binding<String?>, sortsGroups: Bool = true, expanded: Set<String> = []) {
        self.groups = groups
        _selection = selection
        self.sortsGroups = sortsGroups
        _expanded = State(initialValue: expanded)
    }

    private var rows: [FindingTableRow] {
        let groups = sortsGroups ? groups.byReclaimable : groups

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
                .onAppear {
                    guard let selection else { return }

                    proxy.scrollTo(selection, anchor: .center)
                }
        }
    }

    private var table: some View {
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

private struct FindingTableRow: Identifiable {
    enum Content {
        case group(FindingGroup)
        case finding(Finding)
        case context(Finding, [Finding])
    }

    let id: String
    let content: Content
    let depth: Int
    let isLast: Bool
    let continuing: [Bool]
    let childCount: Int
    let isExpanded: Bool

    var isExpandable: Bool { childCount > 0 }

    var isContext: Bool {
        guard case .context = content else { return false }

        return true
    }

    var isToggleable: Bool { isExpandable }

    var isSizeBlank: Bool {
        switch content {
        case let .group(group): !group.showsSize
        case .context: true
        case .finding: false
        }
    }

    var size: Int64? {
        switch content {
        case let .group(group): group.size
        case let .finding(finding): finding.size
        case .context: nil
        }
    }

    var reclaimable: Int64? {
        switch content {
        case let .group(group):
            group.reclaimable
        case let .finding(finding):
            finding.reclaimable
        case let .context(_, children):
            children.compactMap(\.reclaimable).reduce(0, +)
        }
    }

    var reclaimableHelp: String {
        guard case let .finding(finding) = content, finding.reclaimable == nil else { return "" }

        return finding.summary
    }
}

private struct FindingName: View {
    let row: FindingTableRow

    private static let slot: CGFloat = 16
    private static let afterChevron: CGFloat = 6
    private static let afterMarker: CGFloat = 8
    private static let titleGap: CGFloat = 6
    private static let subtitleGap: CGFloat = 2
    private static let rowInset: CGFloat = 4

    var body: some View {
        HStack(spacing: 0) {
            Group {
                if row.isExpandable {
                    Image(systemName: "chevron.right")
                        .font(.detail.weight(.semibold))
                        .tone(.textTertiary)
                        .rotationEffect(.degrees(row.isExpanded ? 90 : 0))
                } else {
                    Color.clear
                }
            }
            .frame(width: Self.slot)
            .padding(.leading, CGFloat(row.depth) * TreeGuide.indent)
            .padding(.trailing, Self.afterChevron)

            switch row.content {
            case let .group(group):
                HStack(spacing: Self.afterMarker) {
                    GroupMarker(group: group)

                    HStack(spacing: Self.titleGap) {
                        Text(group.title)
                            .font(.headline)
                            .tone(.textPrimary)

                        Text(group.count, format: .number)
                            .tone(.textTertiary)
                    }
                }
            case let .finding(finding):
                VStack(alignment: .leading, spacing: Self.subtitleGap) {
                    HStack(spacing: Self.titleGap) {
                        Text(finding.title)
                            .font(.headline)
                            .tone(.textPrimary)

                        if let tag = finding.tag {
                            FindingTag(title: tag)
                        }
                    }

                    FindingSubtitle(finding: finding)
                }
            case let .context(finding, _):
                VStack(alignment: .leading, spacing: Self.subtitleGap) {
                    Text(finding.title)
                        .tone(.textSecondary)

                    FindingSubtitle(finding: finding)
                }
            }
        }
        .lineLimit(1)
        .padding(.vertical, Spacing.tight)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(alignment: .leading) {
            TreeGuide(
                depth: row.depth,
                isLast: row.isLast,
                continuing: row.continuing,
                isExpanded: row.isExpanded,
                isLeaf: !row.isExpandable,
                inset: Self.rowInset
            )
        }
    }
}

struct GroupMarker: View {
    let group: FindingGroup

    private static let size: CGFloat = 8
    private static let radius: CGFloat = 2

    var body: some View {
        if let symbol = group.symbol {
            Image(systemName: symbol)
                .font(.detail)
                .tone(group.color)
                .frame(width: Self.size)
        } else {
            RoundedRectangle(cornerRadius: Self.radius)
                .fill(group.color)
                .frame(width: Self.size, height: Self.size)
        }
    }
}

struct FindingSubtitle: View {
    let finding: Finding

    var body: some View {
        if let subtitle = finding.subtitle {
            Text(subtitle)
                .font(.detail)
                .tone(.textTertiary)
                .truncationMode(.tail)
        } else if let path = finding.paths.first?.displayPath {
            Text(path)
                .font(.path)
                .tone(.textTertiary)
                .truncationMode(.middle)
        }
    }
}

private struct SafetyCell: View {
    let row: FindingTableRow

    var body: some View {
        Group {
            if case let .finding(finding) = row.content {
                SafetyBadge(safety: finding.safety)
                    .help(finding.safetyReason)
            } else {
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct SizeText: View {
    let bytes: Int64?
    var isBlank = false
    var isMuted = false

    var body: some View {
        Text(isBlank ? "" : bytes?.fileSize ?? String(localized: .valueNone))
            .monospacedDigit()
            .tone(isMuted ? .textTertiary : .textPrimary)
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

private extension View {
    func rowToggle(_ row: FindingTableRow, action: @escaping (FindingTableRow) -> Void) -> some View {
        frame(maxHeight: .infinity)
            .contentShape(.rect)
            .onTapGesture {
                guard row.isToggleable else { return }

                action(row)
            }
            .accessibilityAddTraits(row.isToggleable ? .isButton : [])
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
