public struct SafetyVerdict: Sendable, Equatable {
    public let level: Safety
    public let reason: String

    public init(level: Safety, reason: String) {
        self.level = level
        self.reason = reason
    }
}
