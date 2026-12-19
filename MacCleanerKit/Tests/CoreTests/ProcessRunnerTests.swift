import Core
import Testing

struct ProcessRunnerTests {
    @Test func missingExecutableIsNotInstalled() async {
        let runner = ProcessRunner(files: StubFiles())

        await #expect(throws: CommandError.notInstalled) {
            try await runner.run(.dockerSystemDF)
        }
    }
}
