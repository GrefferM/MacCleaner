import Core
import Foundation

extension AgentPart.Kind {
    var title: LocalizedStringResource {
        switch self {
        case .temporary: .agentTemporaryTitle
        case .nested: .agentNestedTitle
        case .builds: .agentBuildsTitle
        case .versions: .agentVersionsTitle
        case .machines: .agentMachinesTitle
        case .history: .agentHistoryTitle
        case .rest: .agentRestTitle
        }
    }

    var summary: LocalizedStringResource {
        switch self {
        case .temporary, .nested: .agentTemporarySummary
        case .builds: .agentBuildsSummary
        case .versions: .agentVersionsSummary
        case .machines: .agentMachinesSummary
        case .history: .agentHistorySummary
        case .rest: .agentRestSummary
        }
    }

    var proposal: SafetyProposal {
        switch self {
        case .temporary: SafetyProposal(.safe, because: .agentTemporarySafety)
        case .nested: SafetyProposal(.review, because: .agentNestedSafety)
        case .builds: SafetyProposal(.safe, because: .agentBuildsSafety)
        case .versions: SafetyProposal(.safe, because: .agentVersionsSafety)
        case .machines: SafetyProposal(.review, because: .agentMachinesSafety)
        case .history: SafetyProposal(.review, because: .agentHistorySafety)
        case .rest: SafetyProposal(.protected, because: .agentRestSafety)
        }
    }
}
