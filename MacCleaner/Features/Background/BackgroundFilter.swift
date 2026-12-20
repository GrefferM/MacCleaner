import Core
import SwiftUI

enum BackgroundFilter: CaseIterable {
    case all
    case running
    case missing

    var title: LocalizedStringResource {
        switch self {
        case .all: .backgroundFilterAll
        case .running: .backgroundFilterRunning
        case .missing: .backgroundFilterMissing
        }
    }

    func matches(_ finding: Finding) -> Bool {
        switch self {
        case .all: true
        case .running: finding.state?.isRunning == true
        case .missing: finding.flags.contains(.ownerMissing)
        }
    }
}
