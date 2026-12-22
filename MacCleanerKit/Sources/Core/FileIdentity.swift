import Foundation

public struct FileIdentity: Hashable, Codable, Sendable {
    public let number: UInt64
    public let created: Date
    public let kind: String

    public init(number: UInt64, created: Date, kind: String) {
        self.number = number
        self.created = created
        self.kind = kind
    }
}
