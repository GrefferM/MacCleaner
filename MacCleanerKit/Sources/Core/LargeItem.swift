import Foundation

public struct LargeItem: Sendable {
    public let url: URL
    public let size: Int64
    public let modified: Date?

    public init(url: URL, size: Int64, modified: Date? = nil) {
        self.url = url
        self.size = size
        self.modified = modified
    }
}
