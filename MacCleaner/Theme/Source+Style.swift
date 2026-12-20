import Core
import SwiftUI

extension Source {
    var title: LocalizedStringResource {
        switch self {
        case .appBundle: .sourceAppBundle
        case .appStore: .sourceAppStore
        case .homebrew: .sourceHomebrew
        case .npm: .sourceNpm
        case .pip: .sourcePip
        case .uvInstall: .sourceUv
        case .goInstall: .sourceGoInstall
        case .curlScript: .sourceCurlScript
        case .pkgInstaller: .sourcePkgInstaller
        case .gitClone: .sourceGitClone
        case .manualCopy: .sourceManualCopy
        case .system: .sourceSystem
        case .unknown: .sourceUnknown
        }
    }

    var symbol: String {
        switch self {
        case .appBundle: "app"
        case .appStore: "bag"
        case .homebrew: "mug"
        case .npm, .pip, .uvInstall, .goInstall: "shippingbox"
        case .curlScript: "terminal"
        case .pkgInstaller: "archivebox"
        case .gitClone: "arrow.triangle.branch"
        case .manualCopy: "doc.on.doc"
        case .system: "apple.logo"
        case .unknown: "questionmark"
        }
    }
}
