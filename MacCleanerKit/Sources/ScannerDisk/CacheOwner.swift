enum CacheOwner: Hashable, Sendable {
    enum AppMatch: Hashable, Sendable {
        case bundleID
        case name
        case vendor
    }

    enum ToolMatch: Hashable, Sendable {
        case exact
        case similar
        case system
    }

    case apps([InstalledApp], AppMatch)
    case tool(name: String, location: String, match: ToolMatch)
    case macOS(name: String, path: String)
    case reported(tool: String, command: String)
    case missingApp(bundleID: String)
    case system
    case unknown
}

struct InstalledApp: Hashable, Sendable {
    let name: String
    let bundleID: String
}
