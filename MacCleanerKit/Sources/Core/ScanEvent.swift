public enum ScanEvent: Sendable {
    case progress(path: String, fraction: Double?)
    case finding(Finding)
    case unreadable(UnreadablePath)
    case coverage(Coverage)
}
