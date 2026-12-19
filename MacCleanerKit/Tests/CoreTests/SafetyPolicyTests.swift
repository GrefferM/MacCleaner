import Core
import Testing

struct SafetyPolicyTests {
    @Test func missingProposalIsProtected() {
        let verdict = SafetyPolicy.assess(nil, scanner: .disk, hasEvidence: false)

        #expect(verdict.level == .protected)
    }

    @Test func blankReasonIsProtected() {
        let verdict = SafetyPolicy.assess(SafetyProposal(.safe, because: "  "), scanner: .disk, hasEvidence: false)

        #expect(verdict.level == .protected)
    }

    @Test func proposalWithReasonIsAccepted() {
        let proposal = SafetyProposal(.safe, because: "Кеш відновиться при наступній збірці.")
        let verdict = SafetyPolicy.assess(proposal, scanner: .disk, hasEvidence: false)

        #expect(verdict == SafetyVerdict(level: .safe, reason: proposal.reason))
    }

    @Test func leftoverWithoutEvidenceIsCappedAtReview() {
        let proposal = SafetyProposal(.safe, because: "Схоже на залишок.")
        let verdict = SafetyPolicy.assess(proposal, scanner: .leftovers, hasEvidence: false)

        #expect(verdict.level == .review)
    }

    @Test func leftoverWithEvidenceKeepsProposal() {
        let proposal = SafetyProposal(.safe, because: "Бандл з таким ідентифікатором не знайдено.")
        let verdict = SafetyPolicy.assess(proposal, scanner: .leftovers, hasEvidence: true)

        #expect(verdict.level == .safe)
    }

    @Test func riskyLeftoverWithoutEvidenceStaysRisky() {
        let proposal = SafetyProposal(.risky, because: "Може містити налаштування.")
        let verdict = SafetyPolicy.assess(proposal, scanner: .leftovers, hasEvidence: false)

        #expect(verdict.level == .risky)
    }
}
