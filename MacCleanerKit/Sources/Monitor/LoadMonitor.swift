import Core
import Foundation

public actor LoadMonitor {
    private let runner: any ProcessRunning
    private var ticks: ProcessorTicks?
    private var times: [Int: Double] = [:]
    private var measured: ContinuousClock.Instant?

    public init(runner: any ProcessRunning) {
        self.runner = runner
    }

    public func processor() -> Double? {
        let earlier = ticks

        ticks = HostStatistics.ticks()

        guard let earlier, let ticks else { return nil }

        return ticks.usage(since: earlier)
    }

    public func memory() -> MemoryUsage? {
        HostStatistics.memory()
    }

    public func apps() async -> [AppLoad]? {
        guard let output = try? await runner.run(.processTimes) else { return nil }

        let samples = ProcessSample.parse(String(bytes: output.stdout, encoding: .utf8) ?? "")
        let now = ContinuousClock.now
        let earlier = times
        let start = measured

        times = Dictionary(samples.map { ($0.pid, $0.time) }) { first, _ in first }
        measured = now

        guard let start else { return nil }

        return AppLoad.groups(
            samples,
            since: earlier,
            elapsed: (now - start) / .seconds(1),
            cores: ProcessInfo.processInfo.activeProcessorCount,
            footprint: Footprint.bytes
        )
    }

    public func reset() {
        ticks = nil
        times = [:]
        measured = nil
    }
}
