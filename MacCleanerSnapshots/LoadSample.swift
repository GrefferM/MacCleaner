import Foundation
@testable import MacCleaner
import Monitor

actor LoadSample: LoadMeasuring {
    private static let total: Int64 = 17_179_869_184

    private static let loads = [
        load("/Applications/Xcode.app", 0.34, 2_900_000_000),
        load("/Applications/Safari.app", 0.12, 1_640_000_000),
        load("/System/Applications/Music.app", 0.06, 412_000_000),
        load("/System/Applications/Photos.app", 0.04, 380_000_000),
        load("/System/Applications/Mail.app", 0.03, 296_000_000),
        load("/System/Applications/Notes.app", 0.02, 154_000_000),
        load("/System/Applications/Calendar.app", 0.01, 121_000_000),
        load("/System/Applications/Maps.app", 0.01, 98_000_000),
    ]

    private var step = 0.0

    @MainActor static func store() async throws -> LoadStore {
        let store = LoadStore(
            monitor: LoadSample(),
            volumes: StubVolumes(available: 312_000_000_000),
            interval: .milliseconds(10)
        )

        let measuring = Task { await store.run() }

        while store.processor.count < LoadStore.historyLength {
            try await Task.sleep(for: .milliseconds(20))
        }

        measuring.cancel()

        return store
    }

    func processor() -> Double? {
        step += 1

        return 0.42 + 0.16 * sin(step / 5) + 0.09 * sin(step / 1.7)
    }

    func memory() -> MemoryUsage? {
        MemoryUsage(used: Int64(Double(Self.total) * (0.55 + 0.05 * sin(step / 9))), total: Self.total)
    }

    func apps() -> [AppLoad]? { Self.loads }

    func reset() {}

    private static func load(_ path: String, _ processor: Double, _ memory: Int64) -> AppLoad {
        AppLoad(url: URL(filePath: path), processor: processor, memory: memory)
    }
}
