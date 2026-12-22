import Core

extension FindingTableRow {
    var bulk: [Finding]? {
        switch content {
        case let .group(group): group.findings.flatMap { group.contexts[$0.id] ?? [$0] }
        case let .context(_, children): children
        case let .finding(finding): finding.markObstacle == nil ? nil : finding.children
        }
    }
}
