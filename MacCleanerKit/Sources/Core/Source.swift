public enum Source: Codable, Sendable {
    case appBundle
    case appStore
    case homebrew
    case npm
    case pip
    case uvInstall
    case goInstall
    case curlScript
    case pkgInstaller
    case gitClone
    case manualCopy
    case system
    case unknown
}
