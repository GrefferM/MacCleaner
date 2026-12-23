import Foundation

public enum AllowedCommand: Hashable, Sendable {
    case dockerSystemDF
    case dockerVolumes
    case dockerEndpoint
    case simulators
    case simulatorRuntimes
    case npmCache
    case goCaches
    case pipCache
    case brewCache
    case uvCache
    case launchctlList
    case launchctlDisabled
    case launchctlSystemDisabled
    case processes
    case processTimes
    case processTree
    case processMemory
    case packages
    case packageInfo(PackageID)
    case packageFiles(PackageID)
    case spotlightStatus

    public static let packageCaches: [AllowedCommand] = [.npmCache, .goCaches, .pipCache, .brewCache, .uvCache]

    var executables: [String] {
        switch self {
        case .dockerSystemDF, .dockerVolumes, .dockerEndpoint:
            ToolPaths.docker
        case .goCaches:
            ["/usr/local/go/bin/go"] + ToolPaths.inBinRoots("go")
        case .uvCache:
            ToolPaths.uvTool
        case .pipCache:
            ToolPaths.inBinRoots("pip3") + ["/Library/Frameworks/Python.framework/Versions/Current/bin/pip3"]
        case .launchctlList, .launchctlDisabled, .launchctlSystemDisabled:
            ["/bin/launchctl"]
        case .processes, .processTimes, .processTree:
            ["/bin/ps"]
        case .processMemory:
            ["/usr/bin/top"]
        case .packages, .packageInfo, .packageFiles:
            ["/usr/sbin/pkgutil"]
        case .spotlightStatus:
            ["/usr/bin/mdutil"]
        case .simulators, .simulatorRuntimes:
            ToolPaths.xcrun
        case .npmCache, .brewCache:
            ToolPaths.inBinRoots(tool)
        }
    }

    var arguments: [String] {
        switch self {
        case .dockerSystemDF: ["system", "df", "--format", "{{json .}}"]
        case .dockerVolumes: ["system", "df", "--verbose", "--format", "{{json .Volumes}}"]
        case .dockerEndpoint: ["context", "inspect", "--format", "{{.Endpoints.docker.Host}}"]
        case .simulators: ["simctl", "list", "devices", "--json"]
        case .simulatorRuntimes: ["simctl", "runtime", "list", "--json"]
        case .npmCache: ["config", "get", "cache"]
        case .goCaches: ["env", "GOMODCACHE", "GOCACHE"]
        case .pipCache: ["cache", "dir"]
        case .brewCache: ["--cache"]
        case .uvCache: ["cache", "dir"]
        case .launchctlList: ["list"]
        case .launchctlDisabled: ["print-disabled", "gui/\(getuid())"]
        case .launchctlSystemDisabled: ["print-disabled", "system"]
        case .processes: ["-axo", "pid=,%cpu=,rss=,comm="]
        case .processTimes: ["-axwwo", "pid=,time=,rss=,comm="]
        case .processTree: ["-axwwo", "pid=,ppid=,rss=,comm="]
        case .processMemory: ["-l", "1", "-stats", "pid,mem"]
        case .packages: ["--pkgs"]
        case let .packageInfo(id): ["--pkg-info-plist", id.value]
        case let .packageFiles(id): ["--files", id.value]
        case .spotlightStatus: ["-s", "/"]
        }
    }

    public var tool: String {
        switch self {
        case .dockerSystemDF, .dockerVolumes, .dockerEndpoint: "docker"
        case .simulators, .simulatorRuntimes: "xcrun"
        case .npmCache: "npm"
        case .goCaches: "go"
        case .pipCache: "pip"
        case .brewCache: "brew"
        case .uvCache: "uv"
        case .launchctlList, .launchctlDisabled, .launchctlSystemDisabled: "launchctl"
        case .processes, .processTimes, .processTree: "ps"
        case .processMemory: "top"
        case .packages, .packageInfo, .packageFiles: "pkgutil"
        case .spotlightStatus: "mdutil"
        }
    }

    public var commandLine: String { ([name] + arguments).joined(separator: " ") }

    private var name: String { self == .pipCache ? "pip3" : tool }
}
