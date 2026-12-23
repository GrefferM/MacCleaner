@testable import Cleanup
import Core
import Foundation
import Testing
import TestSupport

struct ToolRunnerTests {
    private func run(_ process: StubProcess, sizes: [Int64] = [100]) async throws -> Int64? {
        let meter = SpaceMeter(
            files: ShrinkingFiles(sizes),
            url: URL(filePath: "/Docker.raw"),
            interval: .milliseconds(1),
            attempts: 4
        )

        let checker = ToolChecker(reader: process, files: ReadOnlyFS())

        return try await ToolRunner(checker: checker, launcher: process) { _ in meter }.run(.dockerBuildCache)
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

    private func delete(_ ids: [UUID], with process: RuntimeProcess) async throws -> Int64? {
        let checker = ToolChecker(
            reader: process,
            files: ReadOnlyFS(),
            interval: .milliseconds(1),
            attempts: 3
        )

        return try await ToolRunner(checker: checker, launcher: process) { _ in nil }.run(.simulatorRuntime(ids))
    }

    @Test func deletesEveryRecordOfRuntime() async throws {
        let ids = [UUID(), UUID()].sorted { $0.uuidString < $1.uuidString }

        #expect(try await delete(ids, with: RuntimeProcess(ids)) == nil)

        await #expect(throws: CleanupObstacle.runtimeRemains) {
            try await delete(ids, with: RuntimeProcess(ids, stuck: [ids[1]]))
        }

        await #expect(throws: CleanupObstacle.changed) { try await delete([ids[0]], with: RuntimeProcess(ids)) }
    }

    @Test func packageMustReallyDisappear() async throws {
        let home = try TemporaryDirectory()
        let folder = try home.file("Cellar/tool/1.0/bin/tool", bytes: 1)
        let package = try #require(ToolPackage(name: "tool", folder: folder))
        let command = CleanupCommand.brewFormula(package, prefix: home.url, isMultiVersion: false)

        func run(_ process: PackageProcess) async throws -> Int64? {
            let checker = ToolChecker(reader: process, files: ReadOnlyFS())

            return try await ToolRunner(checker: checker, launcher: process) { _ in nil }.run(command)
        }

        await #expect(throws: CleanupObstacle.packageRemains) { try await run(PackageProcess()) }
        #expect(try await run(PackageProcess(removed: folder)) == nil)
        await #expect(throws: CleanupObstacle.missing) { try await run(PackageProcess()) }
    }
}
