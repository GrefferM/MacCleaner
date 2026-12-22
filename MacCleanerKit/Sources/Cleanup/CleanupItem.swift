import Core
import Foundation

public struct CleanupItem: Identifiable, Hashable, Sendable {
    public let findingID: String
    public let scanner: ScannerID
    public let title: String
    public let url: URL
    public let size: Int64
    public let safety: Safety
    public let identity: FileIdentity

    public var id: URL { url }

    public init(finding: Finding, url: URL, size: Int64, identity: FileIdentity) {
        findingID = finding.id
        scanner = finding.scanner
        title = finding.title
        safety = finding.safety
        self.url = url
        self.size = size
        self.identity = identity
    }
}
