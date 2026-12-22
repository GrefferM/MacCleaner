import Core
import Foundation

public struct CleanupEntry: Identifiable, Hashable, Codable, Sendable {
    public enum State: Hashable, Codable, Sendable {
        case started
        case trashed
        case restored(Date?)
        case failed(CleanupObstacle)
    }

    public let id: UUID
    public let operation: UUID
    public let date: Date
    public let findingID: String
    public let scanner: ScannerID
    public let title: String
    public let original: URL
    public let size: Int64
    public let identity: FileIdentity
    public var trashed: URL?
    public var state: State

    public init(_ item: CleanupItem, operation: UUID, date: Date = .now, trashed: URL? = nil, state: State = .started) {
        id = UUID()
        self.operation = operation
        self.date = date
        findingID = item.findingID
        scanner = item.scanner
        title = item.title
        original = item.url
        size = item.size
        identity = item.identity
        self.trashed = trashed
        self.state = state
    }
}
