import Core
import Foundation

public struct CleanupItem: Identifiable, Hashable, Sendable {
    public let findingID: String
    public let scanner: ScannerID
    public let title: String
    public let target: CleanupTarget
    public let size: Int64
    public let safety: Safety
    public let reason: String
    public let requires: String?

    public init(finding: Finding, target: CleanupTarget, size: Int64) {
        findingID = finding.id
        scanner = finding.scanner
        title = finding.title
        safety = finding.safety
        reason = finding.safetyReason
        requires = nil
        self.target = target
        self.size = size
    }

    public init(
        finding: Finding,
        attachment: AttachedItem,
        target: CleanupTarget,
        size: Int64,
        requires: String?
    ) {
        findingID = finding.id
        scanner = finding.scanner
        title = "\(finding.title) · \(attachment.place)"
        safety = attachment.safety
        reason = attachment.reason
        self.requires = requires
        self.target = target
        self.size = size
    }

    public var id: String { url?.path(percentEncoded: false) ?? command?.commandLine ?? findingID }

    public var url: URL? {
        guard case let .file(url, _) = target else { return nil }

        return url
    }

    var isEmptied: Bool {
        guard let url, let requires else { return false }

        return URL(filePath: requires).isInside(url)
    }

    public var identity: FileIdentity? {
        guard case let .file(_, identity) = target else { return nil }

        return identity
    }

    public var command: CleanupCommand? {
        guard case let .command(command) = target else { return nil }

        return command
    }
}
