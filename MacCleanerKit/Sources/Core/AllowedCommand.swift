import Foundation

public enum AllowedCommand: Hashable, Sendable {
    case dockerSystemDF
    case npmCache
    case goCaches
    case pipCache
    case brewCache
    case uvCache
    case launchctlList
    case launchctlDisabled
    case processes
    case packages
    case packageInfo(PackageID)
    case packageFiles(PackageID)
    case spotlightStatus

    public static let packageCaches: [AllowedCommand] = [.npmCache, .goCaches, .pipCache, .brewCache, .uvCache]

    private static let binRoots = ["/opt/homebrew/bin", "/usr/local/bin"]

    var executables: [String] {
        switch self {
        case .dockerSystemDF:
            Self.binRoots.map { "\($0)/docker" } + ["/Applications/Docker.app/Contents/Resources/bin/docker"]
        case .goCaches:
            ["/usr/local/go/bin/go"] + Self.binRoots.map { "\($0)/go" }
        case .uvCache:
            Self.binRoots.map { "\($0)/uv" } + [".local/bin/uv", ".cargo/bin/uv"].map(Self.inHome)
        case .pipCache:
            Self.binRoots.map { "\($0)/pip3" } + ["/Library/Frameworks/Python.framework/Versions/Current/bin/pip3"]
        case .launchctlList, .launchctlDisabled:
            ["/bin/launchctl"]
        case .processes:
            ["/bin/ps"]
        case .packages, .packageInfo, .packageFiles:
            ["/usr/sbin/pkgutil"]
        case .spotlightStatus:
            ["/usr/bin/mdutil"]
        case .npmCache, .brewCache:
            Self.binRoots.map { "\($0)/\(tool)" }
        }
    }

    var arguments: [String] {
        switch self {
        case .dockerSystemDF: ["system", "df", "--format", "{{json .}}"]
        case .npmCache: ["config", "get", "cache"]
        case .goCaches: ["env", "GOMODCACHE", "GOCACHE"]
        case .pipCache: ["cache", "dir"]
        case .brewCache: ["--cache"]
        case .uvCache: ["cache", "dir"]
        case .launchctlList: ["list"]
        case .launchctlDisabled: ["print-disabled", "gui/\(getuid())"]
        case .processes: ["-axo", "pid=,%cpu=,rss=,comm="]
        case .packages: ["--pkgs"]
        case let .packageInfo(id): ["--pkg-info-plist", id.value]
        case let .packageFiles(id): ["--files", id.value]
        case .spotlightStatus: ["-s", "/"]
        }
    }

    public var tool: String {
        switch self {
        case .dockerSystemDF: "docker"
        case .npmCache: "npm"
        case .goCaches: "go"
        case .pipCache: "pip"
        case .brewCache: "brew"
        case .uvCache: "uv"
        case .launchctlList, .launchctlDisabled: "launchctl"
        case .processes: "ps"
        case .packages, .packageInfo, .packageFiles: "pkgutil"
        case .spotlightStatus: "mdutil"
        }
    }

    public var commandLine: String { ([name] + arguments).joined(separator: " ") }

    private var name: String { self == .pipCache ? "pip3" : tool }

    private static func inHome(_ path: String) -> String {
        URL.homeDirectory.appending(path: path).path(percentEncoded: false)
    }
}
