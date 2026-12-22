import Core
import Foundation

public struct CleanupEntry: Identifiable, Hashable, Codable, Sendable {
    public enum State: Hashable, Codable, Sendable {
        case started
        case trashed
        case restored
        case failed(CleanupObstacle)
    }

    public let id: UUID
    public let date: Date
    public let title: String
    public let original: URL
    public let size: Int64
    public let identity: FileIdentity
    public internal(set) var trashed: URL?
    public internal(set) var state: State

    init(_ item: CleanupItem) {
        id = UUID()
        date = .now
        title = item.title
        original = item.url
        size = item.size
        identity = item.identity
        state = .started
    }
}
