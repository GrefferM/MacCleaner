import Core
import SwiftUI

struct FindingTable: View {
    let findings: [Finding]

    @State private var collapsed: Set<Finding.ID> = []
    @State private var visibleCounts: [Finding.ID: Int] = [:]
    @State private var reveals: [Finding.ID: Task<Void, Never>] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var rows: [FindingTableRow] {
        findings.flatMap { finding in
            let children = finding.children ?? []
            let isExpanded = !children.isEmpty && !collapsed.contains(finding.id)
            let visible = visibleCounts[finding.id] ?? (isExpanded ? children.count : 0)
            let parent = FindingTableRow(finding: finding, branch: .root, isExpanded: isExpanded)

            let shown = children.prefix(visible).enumerated().map { index, child in
                FindingTableRow(finding: child, branch: index == visible - 1 ? .lastChild : .child, isExpanded: false)
            }

            return [parent] + shown
        }
    }

    var body: some View {
        Table(rows) {
            TableColumn(String(localized: .columnName)) { row in
                FindingName(row: row)
                    .rowToggle(row, action: toggle)
            }
            .width(min: 160, ideal: 220)

            TableColumn(String(localized: .columnSize)) { row in
                SizeText(bytes: row.finding.size)
                    .rowToggle(row, action: toggle)
            }
            .width(90)

            TableColumn(String(localized: .columnReclaimable)) { row in
                SizeText(bytes: row.finding.reclaimable)
                    .help(row.finding.reclaimable == nil ? row.finding.summary : "")
                    .rowToggle(row, action: toggle)
            }
            .width(110)

            TableColumn(String(localized: .columnSafety)) { row in
                SafetyBadge(safety: row.finding.safety)
                    .help(row.finding.safetyReason)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .rowToggle(row, action: toggle)
            }
            .width(124)
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private func toggle(_ row: FindingTableRow) {
        let id = row.id
        let count = row.finding.children?.count ?? 0
        let from = visibleCounts[id] ?? (row.isExpanded ? count : 0)
        let target = row.isExpanded ? 0 : count

        reveals[id]?.cancel()

        withAnimation(Motion.animation(Motion.standard, reduceMotion: reduceMotion)) {
            if row.isExpanded {
                collapsed.insert(id)
            } else {
                collapsed.remove(id)
            }
        }

        guard !reduceMotion else {
            visibleCounts[id] = nil

            return
        }

        visibleCounts[id] = from
        reveals[id] = Task { await cascade(id, from: from, to: target) }
    }

    private func cascade(_ id: Finding.ID, from: Int, to target: Int) async {
        let step = target > from ? 1 : -1
        let interval = step > 0 ? Motion.stagger : Motion.staggerOut
        var visible = from

        while visible != target {
            try? await Task.sleep(for: interval)

            guard !Task.isCancelled else { return }

            visible += step

            withAnimation(Motion.quick) {
                visibleCounts[id] = visible
            }
        }

        visibleCounts[id] = nil
        reveals[id] = nil
    }
}

private struct FindingTableRow: Identifiable {
    enum Branch {
        case root
        case child
        case lastChild
    }

    let finding: Finding
    let branch: Branch
    let isExpanded: Bool

    var id: Finding.ID { finding.id }
    var isExpandable: Bool { finding.children != nil }
    var isChild: Bool { branch != .root }
}

private struct FindingName: View {
    let row: FindingTableRow

    private static let disclosureWidth: CGFloat = 12
    private static let subtitleGap: CGFloat = 2

    var body: some View {
        HStack(spacing: Spacing.regular) {
            Group {
                if row.isExpandable {
                    Image(systemName: "chevron.right")
                        .font(.detail.weight(.semibold))
                        .foregroundStyle(.textTertiary)
                        .rotationEffect(.degrees(row.isExpanded ? 90 : 0))
                } else {
                    Color.clear
                }
            }
            .frame(width: Self.disclosureWidth)
            .padding(.leading, row.isChild ? Spacing.regular : 0)

            VStack(alignment: .leading, spacing: Self.subtitleGap) {
                Text(row.finding.title)
                    .font(.headline)
                    .foregroundStyle(.textPrimary)

                if let subtitle = row.finding.subtitle {
                    Text(subtitle)
                        .font(.callout)
                        .foregroundStyle(.textTertiary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
        }
        .padding(.vertical, Spacing.tight)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(alignment: .leading) {
            TreeGuide(row: row, disclosureWidth: Self.disclosureWidth)
        }
    }
}

private struct TreeGuide: View {
    let row: FindingTableRow
    let disclosureWidth: CGFloat

    private static let lineWidth: CGFloat = 1
    private static let chevronClearance: CGFloat = 9
    private static let rowInset: CGFloat = 4

    private var stubEnd: CGFloat { Spacing.regular + disclosureWidth + Spacing.regular - Spacing.small }

    var body: some View {
        Canvas { context, size in
            let x = disclosureWidth / 2
            let middle = size.height / 2
            var path = Path()

            switch row.branch {
            case .root:
                guard row.isExpanded else { return }

                path.move(to: CGPoint(x: x, y: middle + Self.chevronClearance))
                path.addLine(to: CGPoint(x: x, y: size.height))
            case .child, .lastChild:
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: row.branch == .lastChild ? middle : size.height))
                path.move(to: CGPoint(x: x, y: middle))
                path.addLine(to: CGPoint(x: stubEnd, y: middle))
            }

            context.stroke(path, with: .color(.treeLine), lineWidth: Self.lineWidth)
        }
        .frame(width: stubEnd)
        .padding(.vertical, -Self.rowInset)
        .accessibilityHidden(true)
    }
}

private struct SizeText: View {
    let bytes: Int64?

    var body: some View {
        Text(bytes?.fileSize ?? String(localized: .valueNone))
            .monospacedDigit()
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

private extension View {
    func rowToggle(_ row: FindingTableRow, action: @escaping (FindingTableRow) -> Void) -> some View {
        frame(maxHeight: .infinity)
            .contentShape(.rect)
            .onTapGesture {
                guard row.isExpandable else { return }

                action(row)
            }
            .accessibilityAddTraits(row.isExpandable ? .isButton : [])
    }
}

#Preview("Light") {
    FindingTable(findings: PreviewData.findings)
        .frame(width: 800, height: 300)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    FindingTable(findings: PreviewData.findings)
        .frame(width: 800, height: 300)
        .preferredColorScheme(.dark)
}
