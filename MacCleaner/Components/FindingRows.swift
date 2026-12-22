import Core

struct FindingRows {
    let groups: [FindingGroup]
    let expanded: Set<String>
    let visibleCounts: [String: Int]

    var all: [FindingTableRow] {
        groups.enumerated().flatMap { index, group in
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
}
