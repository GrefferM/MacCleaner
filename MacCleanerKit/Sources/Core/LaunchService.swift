import Foundation

public struct LaunchService: Hashable, Sendable {
    public enum Domain: Hashable, Codable, Sendable {
        case user
        case system
    }

    public let label: String
    public let plist: URL
    public let domain: Domain

    public init?(label: String, plist: URL, domain: Domain) {
        guard label.wholeMatch(of: #/[A-Za-z0-9][A-Za-z0-9._@+-]*/#) != nil else { return nil }

        self.label = label
        self.plist = plist
        self.domain = domain
    }

    var domainTarget: String {
        switch domain {
        case .user: "gui/\(getuid())"
        case .system: "system"
        }
    }

    var target: String { "\(domainTarget)/\(label)" }
}
