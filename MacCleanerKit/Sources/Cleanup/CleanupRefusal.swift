import Foundation

public struct CleanupRefusal: Hashable, Sendable {
    public let findingID: String
    public let title: String
    public let url: URL?
    public let obstacle: CleanupObstacle
}
