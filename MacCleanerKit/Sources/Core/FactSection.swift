public struct FactSection: Sendable {
    public let title: String
    public let facts: [Fact]

    public init(_ title: String, _ facts: [Fact]) {
        self.title = title
        self.facts = facts
    }
}
