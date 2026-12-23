import Core
import Foundation

extension LaunchPlist {
    var service: ServiceControl? {
        guard let label else { return nil }

        return switch scope {
        case .userAgent, .globalAgent:
            LaunchService(label: label, plist: url, domain: .user).map(ServiceControl.agent)
        case .daemon:
            LaunchService(label: label, plist: url, domain: .system).map(ServiceControl.daemon)
        }
    }

    func removal(isMissing: Bool) -> Removal {
        guard isMissing else { return .blocked(String(localized: .backgroundSwitchInstead)) }

        return scope == .userAgent ? .trash : .blocked(String(localized: .backgroundSharedFolder))
    }

    func proposal(isMissing: Bool, owner: String?) -> SafetyProposal {
        guard isReadable else { return SafetyProposal(.protected, because: .backgroundUnreadableSafety) }

        if isMissing {
            return SafetyProposal(.review, because: .backgroundMissingSafety)
        }

        if scope == .daemon, let owner {
            return SafetyProposal(.risky, because: .backgroundDaemonSafety(app: owner))
        }

        return SafetyProposal(.review, because: .backgroundAgentSafety)
    }

    var summary: LocalizedStringResource {
        guard isReadable else { return .backgroundUnreadableSummary }

        return scope == .daemon ? .backgroundDaemonSummary : .backgroundAgentSummary
    }

    var schedule: LocalizedStringResource {
        if keepsAlive {
            return .backgroundStartsAlways
        }

        if runsAtLoad {
            return scope == .daemon ? .backgroundStartsAtBoot : .backgroundStartsAtLogin
        }

        return isScheduled ? .backgroundStartsScheduled : .backgroundStartsOnDemand
    }
}
