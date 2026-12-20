public enum CoverageState: Sendable, Equatable {
    case checked
    case skipped(String)
    case failed(String)
}
