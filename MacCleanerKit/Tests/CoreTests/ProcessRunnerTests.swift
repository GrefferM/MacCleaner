import Core
import Testing

struct ProcessRunnerTests {
    @Test func missingExecutableIsNotInstalled() async {
        let runner = ProcessRunner(files: StubFiles())

        await #expect(throws: CommandError.notInstalled) {
            try await runner.run(.dockerSystemDF)
        }
    }

    @Test func survivesCancellationAtAnyMoment() async {
        let runner = ProcessRunner(files: ReadOnlyFS())

        for step in 0..<300 {
            let task = Task { try await runner.run(.processTimes) }

            try? await Task.sleep(for: .microseconds(step * 20))

            task.cancel()
            _ = await task.result
        }

        let output = try? await runner.run(.processTimes)

        #expect(output?.stdout.isEmpty == false)
    }
}
