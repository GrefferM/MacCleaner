import Core
import SwiftUI

enum InstalledSegment: CaseIterable {
    case apps
    case homebrew
    case npm
    case pip
    case goTools
    case outside

    var title: LocalizedStringResource {
        switch self {
        case .apps: .installedSegmentApps
        case .homebrew: .installedSegmentHomebrew
        case .npm: .installedSegmentNpm
        case .pip: .installedSegmentPip
        case .goTools: .installedSegmentGo
        case .outside: .installedSegmentOutside
        }
    }

    func matches(_ finding: Finding) -> Bool {
        guard finding.category != .apps else { return self == .apps }

        return switch finding.source {
        case .appBundle, .appStore: self == .apps
        case .homebrew: self == .homebrew
        case .npm: self == .npm
        case .pip, .uvInstall: self == .pip
        case .goInstall: self == .goTools
        case .curlScript, .pkgInstaller, .gitClone, .manualCopy, .system, .unknown: self == .outside
        }
    }
}
