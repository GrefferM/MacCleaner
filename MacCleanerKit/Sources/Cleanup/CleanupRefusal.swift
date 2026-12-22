import Foundation

public struct CleanupRefusal: Hashable, Sendable {
    public let findingID: String
    public let title: String
    public let url: URL?
    public let size: Int64?
    public let obstacle: CleanupObstacle

    public init(findingID: String, title: String, url: URL?, size: Int64?, obstacle: CleanupObstacle) {
        self.findingID = findingID
        self.title = title
        self.url = url
        self.size = size
        self.obstacle = obstacle
    }
}
