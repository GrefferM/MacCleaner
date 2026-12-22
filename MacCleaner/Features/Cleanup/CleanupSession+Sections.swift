import Cleanup
import Core
import Foundation

extension CleanupSession {
    var sections: [CleanupSection] {
        switch phase {
        case .planning: []
        case .confirming: permanent(plan.items) + levels(plan.items) + refused
        case .running: permanent(chosenItems) + levels(chosenItems)
        case .finished: outcomes(chosenItems)
        }
    }

    private var refused: [CleanupSection] {
        guard !plan.refusals.isEmpty else { return [] }

        let rows = plan.refusals.enumerated().map { index, refusal in
            CleanupRow(
                id: "refused.\(index)",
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

    private func permanent(_ items: [CleanupItem]) -> [CleanupSection] {
        section(.permanent, items.filter { $0.command != nil })
    }

    private func levels(_ items: [CleanupItem]) -> [CleanupSection] {
        Safety.allCases.flatMap { level in
            section(.level(level), items.filter { $0.command == nil && $0.safety == level })
        }
    }

    private func section(_ kind: CleanupSection.Kind, _ members: [CleanupItem]) -> [CleanupSection] {
        guard !members.isEmpty else { return [] }

        let picked = members.filter { chosen.contains($0.id) }
        let isPartial = picked.count < members.count

        return [
            CleanupSection(
                kind: kind,
                rows: rows(members),
                count: isPartial
                    ? String(localized: .cleanupCountPart(done: picked.count, total: members.count))
                    : nil,
                size: picked.reduce(0) { $0 + $1.size }
            )
        ]
    }

    private func outcomes(_ items: [CleanupItem]) -> [CleanupSection] {
        let all = rows(items)

        return [
            CleanupSection(kind: .failed, rows: all.filter { $0.status == .failed }),
            CleanupSection(kind: .trashed, rows: all.filter { $0.status == .done }, size: trashedSize),
            CleanupSection(kind: .removed, rows: all.filter { $0.status == .removed }, size: removedSize),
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
        let (status, reason) = outcome(of: item, isBusy: isBusy)

        return CleanupRow(
            id: item.id,
            title: item.title,
            path: item.place,
            tag: isBusy ? .cleanupTagRunning : finding?.tag,
            reason: reason,
            size: results[item.id]?.size ?? item.size,
            status: status,
            isCommand: item.command != nil
        )
    }

    private func outcome(
        of item: CleanupItem,
        isBusy: Bool
    ) -> (CleanupRow.Status, String) {
        guard phase != .confirming else {
            guard !isLocked(item) else { return (.refused, String(localized: .cleanupReasonLocked)) }

            let reason = item.safety == .safe && item.command == nil ? "" : item.reason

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
        case .removed, .disabled: (.removed, "")
        case .restored: (.returned, "")
        case let .failed(obstacle): (.failed, String(localized: obstacle.text))
        }
    }
}
