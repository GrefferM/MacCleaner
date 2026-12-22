import Foundation

public struct AttachedItem: Hashable, Codable, Sendable {
    public let url: URL
    public let place: String
    public let size: Int64
    public let safety: Safety
    public let reason: String

    public init(url: URL, place: String, size: Int64, safety: Safety, reason: String) {
        self.url = url
        self.place = place
        self.size = size
        self.safety = safety
        self.reason = reason
    }
}
