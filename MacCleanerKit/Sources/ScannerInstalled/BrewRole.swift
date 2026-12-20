import Core
import Foundation

enum BrewRole {
    case requested
    case orphan
    case dependency(users: [String])

    var group: LocalizedStringResource {
        switch self {
        case .requested: .installedBrewGroupRequested
        case .orphan, .dependency: .installedBrewGroupDependencies
        }
    }

    var summary: LocalizedStringResource {
        switch self {
        case .requested: .installedBrewSummaryRequested
        case .orphan: .installedBrewSummaryOrphan
        case .dependency: .installedBrewSummaryDependency
        }
    }

    var how: LocalizedStringResource {
        switch self {
        case .requested: .installedHowRequested
        case .orphan, .dependency: .installedHowDependency
        }
    }

    var users: String {
        switch self {
        case .requested: ""
        case .orphan: String(localized: .installedNobody)
        case let .dependency(users): users.formatted(.list(type: .and))
        }
    }

    var proposal: SafetyProposal {
        switch self {
        case .requested: SafetyProposal(.review, because: .installedBrewRequestedSafety)
        case .orphan: SafetyProposal(.safe, because: .installedBrewOrphanSafety)
        case .dependency: SafetyProposal(.protected, because: .installedBrewDependencySafety(formulas: users))
        }
    }

    var isRequested: Bool { rank == 0 }

    var isOrphan: Bool { rank == 1 }

    var rank: Int {
        switch self {
        case .requested: 0
        case .orphan: 1
        case .dependency: 2
        }
    }
}
