import Foundation

public struct SafetyProposal: Sendable {
    public let level: Safety
    public let reason: String

    public init(_ level: Safety, because reason: String) {
        self.level = level
        self.reason = reason
    }

    public init(_ level: Safety, because reason: LocalizedStringResource) {
        self.init(level, because: String(localized: reason))
    }
}
