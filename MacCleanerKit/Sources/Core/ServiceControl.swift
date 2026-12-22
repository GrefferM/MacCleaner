public enum ServiceControl: Hashable, Sendable {
    case agent(LaunchService)
    case daemon(LaunchService)
    case loginItem
}
