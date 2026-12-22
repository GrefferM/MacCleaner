import Foundation

public struct FactSection: Codable, Sendable {
    public let title: String
    public let facts: [Fact]

    public init(_ title: String, _ facts: [Fact]) {
        self.title = title
        self.facts = facts
    }

    public init(_ title: LocalizedStringResource, _ facts: [Fact]) {
        self.init(String(localized: title), facts)
    }
}
