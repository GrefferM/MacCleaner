import Core
import Foundation
@testable import Monitor
import Testing

struct MonitorTests {
    @Test func usageIsShareOfBusyTicks() {
        let earlier = ProcessorTicks(busy: 100, idle: 900)

        #expect(ProcessorTicks(busy: 125, idle: 975).usage(since: earlier) == 0.25)
        #expect(earlier.usage(since: earlier) == nil)
        #expect(ProcessorTicks(busy: 5, idle: 5).usage(since: earlier) == nil)
    }

    @Test func parsesProcessTimes() {
        let samples = ProcessSample.parse(
            """
              501   1:02.50   2048 /Applications/My App.app/Contents/MacOS/My App
                1 120:00.00   1024 /sbin/launchd
            broken
            """
        )

        #expect(samples.map(\.pid) == [501, 1])
        #expect(samples.map(\.time) == [62.5, 7_200])
        #expect(samples.first?.memory == 2_097_152)
        #expect(samples.first?.path == "/Applications/My App.app/Contents/MacOS/My App")
    }

    @Test func helpersCountTowardsTheirApp() {
        let samples = [
            ProcessSample(pid: 1, time: 12, memory: 10, path: "/Applications/A.app/Contents/MacOS/A"),
            ProcessSample(
                pid: 2,
                time: 6,
                memory: 20,
                path: "/Applications/A.app/Contents/Frameworks/Helper.app/Contents/MacOS/Helper"
            ),
            ProcessSample(pid: 3, time: 50, memory: 5, path: "/usr/bin/tool"),
        ]

        let loads = AppLoad.groups(samples, since: [1: 10, 2: 4], elapsed: 2, cores: 4) { $0 == 2 ? 100 : nil }

        #expect(loads.map(\.name) == ["A", "tool"])
        #expect(loads.map(\.processor) == [0.5, 0])
        #expect(loads.map(\.memory) == [110, 5])
    }

    @Test func measuresThisMac() async throws {
        let monitor = LoadMonitor(runner: ProcessRunner(files: ReadOnlyFS()))

        #expect(await monitor.processor() == nil)
        #expect(await monitor.apps() == nil)

        try await Task.sleep(for: .seconds(1))

        let processor = try #require(await monitor.processor())
        let memory = try #require(await monitor.memory())
        let apps = try #require(await monitor.apps())

        #expect((0...1).contains(processor))
        #expect(memory.used > 1_000_000_000 && memory.used < memory.total)
        #expect(apps.count > 50)
        #expect(apps.reduce(0) { $0 + $1.processor } < 1.2)
    }
}
