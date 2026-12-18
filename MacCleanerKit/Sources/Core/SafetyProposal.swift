public struct SafetyProposal: Sendable {
    public let level: Safety
    public let reason: String

    public init(_ level: Safety, because reason: String) {
        self.level = level
        self.reason = reason
    }
}
