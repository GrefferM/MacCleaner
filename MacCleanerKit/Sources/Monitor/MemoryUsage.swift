public struct MemoryUsage: Equatable, Sendable {
    public let used: Int64
    public let total: Int64

    public init(used: Int64, total: Int64) {
        self.used = used
        self.total = total
    }

    public var fraction: Double { total > 0 ? Double(used) / Double(total) : 0 }
}
