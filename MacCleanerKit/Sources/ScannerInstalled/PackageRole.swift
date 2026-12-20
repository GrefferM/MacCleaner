import Core
import Foundation

enum PackageRole {
    case requested
    case orphan
    case dependency(users: [String])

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

    var isRequested: Bool { rank == 0 }

    var isOrphan: Bool { rank == 1 }

    var rank: Int {
        switch self {
        case .requested: 0
        case .orphan: 1
        case .dependency: 2
        }
    }

    static func of(isRequested: Bool, users: [String]) -> PackageRole {
        guard !isRequested else { return .requested }

        return users.isEmpty ? .orphan : .dependency(users: users)
    }
}
