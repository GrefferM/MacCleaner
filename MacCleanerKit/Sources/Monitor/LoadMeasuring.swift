public protocol LoadMeasuring: Sendable {
    func processor() async -> Double?
    func memory() async -> MemoryUsage?
    func apps() async -> [AppLoad]?
    func reset() async
}
