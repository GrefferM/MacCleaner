import Cleanup
import Core
import Foundation

extension CleanupSession {
    var sections: [CleanupSection] {
        switch phase {
        case .planning: []
        case .confirming: levels(plan.items) + refused
        case .running: levels(chosenItems)
        case .finished: outcomes(chosenItems)
        }
    }

    private var refused: [CleanupSection] {
        guard !plan.refusals.isEmpty else { return [] }

        let rows = plan.refusals.enumerated().map { index, refusal in
            CleanupRow(
                id: URL(filePath: "/refused/\(index)"),
                title: refusal.title,
                path: refusal.url?.displayPath ?? "",
                tag: nil,
                reason: String(localized: refusal.obstacle.text),
                size: refusal.size,
                status: .refused
            )
        }

        return [CleanupSection(kind: .refused, rows: rows)]
    }

    private func levels(_ items: [CleanupItem]) -> [CleanupSection] {
        Safety.allCases.compactMap { level in
            let members = items.filter { $0.safety == level }
            let picked = members.filter { chosen.contains($0.id) }

            guard !members.isEmpty else { return nil }

            return CleanupSection(
                kind: .level(level),
                rows: rows(members),
                count: picked.count == members.count
                    ? nil
                    : String(localized: .cleanupCountPart(done: picked.count, total: members.count)),
                size: picked.reduce(0) { $0 + $1.size }
            )
        }
    }

    private func outcomes(_ items: [CleanupItem]) -> [CleanupSection] {
        let all = rows(items)

        return [
            CleanupSection(kind: .failed, rows: all.filter { $0.status == .failed }),
            CleanupSection(kind: .trashed, rows: all.filter { $0.status == .done }, size: trashedSize),
            CleanupSection(kind: .restored, rows: all.filter { $0.status == .returned }),
            CleanupSection(kind: .untouched, rows: all.filter { $0.status == .waiting }),
        ].filter { !$0.rows.isEmpty }
    }

    private func rows(_ items: [CleanupItem]) -> [CleanupRow] {
        items.sorted { $0.size > $1.size }.map(row)
    }

    private func row(_ item: CleanupItem) -> CleanupRow {
        let finding = findings.first { $0.id == item.findingID }
        let isBusy = phase == .confirming && !running[item.findingID, default: []].isEmpty
        let (status, reason) = outcome(of: item, finding: finding, isBusy: isBusy)

        return CleanupRow(
            id: item.id,
            title: item.title,
            path: item.url.displayPath,
            tag: isBusy ? .cleanupTagRunning : finding?.tag,
            reason: reason,
            size: item.size,
            status: status
        )
    }

    private func outcome(
        of item: CleanupItem,
        finding: Finding?,
        isBusy: Bool
    ) -> (CleanupRow.Status, String) {
        guard phase != .confirming else {
            let reason = item.safety == .safe ? "" : finding?.safetyReason ?? ""

            return (
                .choice(isOn: chosen.contains(item.id)),
                isBusy ? String(localized: .cleanupReasonRunning) : reason
            )
        }

        return switch results[item.id]?.state {
        case nil: (.waiting, "")
        case .started where phase == .finished: (.failed, String(localized: .historyReasonStarted))
        case .started: (.running, "")
        case .trashed: (.done, "")
        case .restored: (.returned, "")
        case let .failed(obstacle): (.failed, String(localized: obstacle.text))
        }
    }
}
