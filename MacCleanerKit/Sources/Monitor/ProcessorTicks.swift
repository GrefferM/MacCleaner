public struct ProcessorTicks: Equatable, Sendable {
    public let busy: UInt64
    public let idle: UInt64

    public init(busy: UInt64, idle: UInt64) {
        self.busy = busy
        self.idle = idle
    }

    public func usage(since earlier: ProcessorTicks) -> Double? {
        guard busy >= earlier.busy, idle >= earlier.idle else { return nil }

        let work = Double(busy - earlier.busy)
        let total = work + Double(idle - earlier.idle)

        return total > 0 ? work / total : nil
    }
}
