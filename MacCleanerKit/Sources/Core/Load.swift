public struct Load: Codable, Sendable {
    public let cpuPercent: Double?
    public let memoryBytes: Int64?

    public init(cpuPercent: Double? = nil, memoryBytes: Int64? = nil) {
        self.cpuPercent = cpuPercent
        self.memoryBytes = memoryBytes
    }
}
