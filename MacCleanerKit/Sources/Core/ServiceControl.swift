public enum ServiceControl: Hashable, Codable, Sendable {
    case agent(LaunchService)
    case daemon(LaunchService)
    case loginItem
    case app(bundleID: String)
}
