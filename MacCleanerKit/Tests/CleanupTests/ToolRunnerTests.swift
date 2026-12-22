@testable import Cleanup
import Core
import Foundation
import Testing

struct ToolRunnerTests {
    private func run(_ process: StubProcess, sizes: [Int64] = [100]) async throws -> Int64? {
        let meter = SpaceMeter(
            files: ShrinkingFiles(sizes),
            url: URL(filePath: "/Docker.raw"),
            interval: .milliseconds(1),
            attempts: 4
        )

        return try await ToolRunner(reader: process, launcher: process, meter: meter).run(.dockerBuildCache)
    }

    @Test func measuresDiskInsteadOfTrustingDocker() async throws {
        let process = StubProcess(result: .success("Total:\t38.65GB\n"))

        #expect(try await run(process, sizes: [100, 70, 70]) == 30)
        #expect(try await run(process) == nil)
    }

    @Test func refusesRemoteDocker() async {
        for endpoint in ["ssh://root@production", "tcp://10.0.0.1:2376", ""] {
            await #expect(throws: CleanupObstacle.remoteTool) { try await run(StubProcess(endpoint: endpoint)) }
        }
    }

    @Test func explainsFailure() async {
        let failed = CommandError.failed(status: 1, message: "volume is in use\n")

        await #expect(throws: CleanupObstacle.tool("volume is in use")) {
            try await run(StubProcess(result: .failure(failed)))
        }

        await #expect(throws: CleanupObstacle.toolMissing) {
            try await run(StubProcess(result: .failure(.notInstalled)))
        }

        await #expect(throws: CleanupObstacle.toolTimedOut) { try await run(StubProcess(result: .failure(.timedOut))) }
    }

    @Test func volumeNameCannotBecomeAnOption() {
        #expect(DockerVolumeName("--force") == nil)
        #expect(DockerVolumeName("a b") == nil)
        #expect(DockerVolumeName("") == nil)
        #expect(DockerVolumeName("app_postgres-data.1").map { CleanupCommand.dockerVolume($0).commandLine }
            == "docker volume rm app_postgres-data.1")
    }
}
