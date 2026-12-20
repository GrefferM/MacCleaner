public struct Coverage: Sendable, Equatable {
    public let category: DiskCategory
    public let state: CoverageState

    public init(_ category: DiskCategory, _ state: CoverageState) {
        self.category = category
        self.state = state
    }
}
