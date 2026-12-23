import Core
import Foundation
import Monitor
import Observation

@Observable
final class LoadStore {
    static let historyLength = 60

    private(set) var processor: [Double] = []
    private(set) var memoryHistory: [Double] = []
    private(set) var memory: MemoryUsage?
    private(set) var volume: VolumeUsage?
    private(set) var apps: [AppLoad] = []

    @ObservationIgnored private let monitor: any LoadMeasuring
    @ObservationIgnored private let volumes: any VolumeReading
    @ObservationIgnored private let interval: Duration

    private static let appsEvery = 3
    private static let volumeEvery = 30

    init(monitor: any LoadMeasuring, volumes: any VolumeReading, interval: Duration = .seconds(1)) {
        self.monitor = monitor
        self.volumes = volumes
        self.interval = interval
    }

    func run() async {
        var tick = 0

        await monitor.reset()

        while !Task.isCancelled {
            await measure(tick)

            tick += 1

            try? await Task.sleep(for: interval)
        }
    }

    private func measure(_ tick: Int) async {
        if let usage = await monitor.processor() {
            processor = appended(usage, to: processor)
        }

        if let usage = await monitor.memory() {
            memory = usage
            memoryHistory = appended(usage.fraction, to: memoryHistory)
        }

        if tick % Self.volumeEvery == 0 {
            volume = try? volumes.usage(of: .homeDirectory)
        }

        if tick == 1 || tick % Self.appsEvery == 0, let loads = await monitor.apps() {
            apps = loads
        }
    }

    private func appended(_ value: Double, to history: [Double]) -> [Double] {
        Array((history + [value]).suffix(Self.historyLength))
    }
}
