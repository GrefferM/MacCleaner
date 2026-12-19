enum CacheOwner: Hashable, Sendable {
    enum AppMatch: Hashable, Sendable {
        case bundleID
        case name
        case vendor
    }

    case apps([InstalledApp], AppMatch)
    case tool(name: String, location: String, isExact: Bool)
    case missingApp(bundleID: String)
    case system
    case unknown
}

struct InstalledApp: Hashable, Sendable {
    let name: String
    let bundleID: String
}
