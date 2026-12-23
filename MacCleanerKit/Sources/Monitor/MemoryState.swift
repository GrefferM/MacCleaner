import Darwin

public struct MemoryState: Equatable, Sendable {
    public let usage: MemoryUsage
    public let swap: Int64

    public init(usage: MemoryUsage, swap: Int64) {
        self.usage = usage
        self.swap = swap
    }

    public static func current() -> MemoryState? {
        guard let usage = HostStatistics.memory() else { return nil }

        var swap = xsw_usage()
        var swapSize = MemoryLayout<xsw_usage>.size

        sysctlbyname("vm.swapusage", &swap, &swapSize, nil, 0)

        return MemoryState(usage: usage, swap: Int64(swap.xsu_used))
    }
}
