public enum RunState: Hashable, Codable, Sendable {
    case running(pid: Int)
    case loaded
    case enabled
    case disabled
    case notLoaded
}
