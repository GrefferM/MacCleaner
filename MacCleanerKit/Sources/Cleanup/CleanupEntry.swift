import Core
import Foundation

public struct CleanupEntry: Identifiable, Hashable, Codable, Sendable {
    public enum State: Hashable, Codable, Sendable {
        case started
        case trashed
        case removed
        case disabled
        case restored(Date?)
        case failed(CleanupObstacle)
    }

    public let id: UUID
    public let operation: UUID
    public let date: Date
    public let findingID: String
    public let scanner: ScannerID
    public let title: String
    public let original: URL?
    public let identity: FileIdentity?
    public let command: String?
    public let service: String?
    public let isAttachment: Bool?
    public internal(set) var size: Int64
    public internal(set) var trashed: URL?
    public var state: State

    public init(_ item: CleanupItem, operation: UUID, date: Date = .now, trashed: URL? = nil, state: State = .started) {
        id = UUID()
        self.operation = operation
        self.date = date
        findingID = item.findingID
        scanner = item.scanner
        title = item.title
        original = item.url
        identity = item.identity
        command = item.command?.commandLine
        service = nil
        isAttachment = item.requires == nil ? nil : true
        size = item.size
        self.trashed = trashed
        self.state = state
    }

    public init(_ finding: Finding, service: LaunchService, date: Date = .now, state: State = .started) {
        id = UUID()
        operation = UUID()
        self.date = date
        findingID = finding.id
        scanner = finding.scanner
        title = finding.title
        original = service.plist
        identity = nil
        command = ServiceCommand.disable(service).commandLine
        self.service = service.label
        isAttachment = nil
        size = 0
        self.state = state
    }

    public var itemID: CleanupItem.ID { original?.path(percentEncoded: false) ?? command ?? findingID }

    func failed(_ obstacle: CleanupObstacle) -> CleanupEntry {
        var copy = self

        copy.state = .failed(obstacle)

        return copy
    }
}
