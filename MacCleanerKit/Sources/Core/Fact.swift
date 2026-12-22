import Foundation

public struct Fact: Codable, Sendable {
    public let label: String
    public let value: String

    public init(_ label: String, _ value: String) {
        self.label = label
        self.value = value
    }

    public init(_ label: LocalizedStringResource, _ value: String) {
        self.init(String(localized: label), value)
    }
}
