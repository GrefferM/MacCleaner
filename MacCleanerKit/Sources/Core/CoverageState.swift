public enum CoverageState: Codable, Sendable, Equatable {
    case checked
    case skipped(String)
    case failed(String)
}
