import Foundation

public enum SafetyPolicy {
    private struct Assessment: Sendable {
        let proposal: SafetyProposal?
        let scanner: ScannerID
        let hasEvidence: Bool
    }

    private typealias Rule = @Sendable (Assessment) -> SafetyVerdict?

    private static let unknown = SafetyVerdict(
        level: .protected,
        reason: "Призначення не встановлено, тому за замовчуванням не чіпати."
    )

    private static let rules: [Rule] = [unassessed, leftoverWithoutEvidence, accepted]

    public static func assess(_ proposal: SafetyProposal?, scanner: ScannerID, hasEvidence: Bool) -> SafetyVerdict {
        let assessment = Assessment(proposal: proposal, scanner: scanner, hasEvidence: hasEvidence)
        return rules.lazy.compactMap { $0(assessment) }.first ?? unknown
    }

    private static func unassessed(_ assessment: Assessment) -> SafetyVerdict? {
        guard let proposal = assessment.proposal,
            !proposal.reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return unknown }
        return nil
    }

    private static func leftoverWithoutEvidence(_ assessment: Assessment) -> SafetyVerdict? {
        guard assessment.scanner == .leftovers, !assessment.hasEvidence,
            let proposal = assessment.proposal, proposal.level < .review
        else { return nil }
        return SafetyVerdict(
            level: .review,
            reason: "Доказів, що це залишок, не знайдено, тому рівень не вище «Перевір». \(proposal.reason)"
        )
    }

    private static func accepted(_ assessment: Assessment) -> SafetyVerdict? {
        assessment.proposal.map { SafetyVerdict(level: $0.level, reason: $0.reason) }
    }
}
