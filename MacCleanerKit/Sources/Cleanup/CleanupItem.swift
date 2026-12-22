import Core
import Foundation

public struct CleanupItem: Hashable, Sendable {
    public let findingID: String
    public let title: String
    public let url: URL
    public let size: Int64
    public let safety: Safety
    public let identity: FileIdentity
}
