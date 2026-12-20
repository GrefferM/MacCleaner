public enum RunState: Hashable, Sendable {
    case running(pid: Int)
    case loaded
    case enabled
    case disabled
    case notLoaded
}
