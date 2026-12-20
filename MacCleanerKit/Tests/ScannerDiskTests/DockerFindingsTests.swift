import Core
import Foundation
@testable import ScannerDisk
import Testing

struct DockerFindingsTests {
    private let home = URL(filePath: "/Users/test")

    private var diskImage: URL {
        home.appending(path: "Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw")
    }

    private func section(
        _ result: Result<Data, CommandError>,
        sizes: [URL: Int64] = [:]
    ) async throws -> SectionResult {
        let docker = DockerFindings(files: StubFiles(sizes: sizes), runner: StubRunner(result: result), home: home)

        return try await docker.collect()
    }

    private func findings(_ result: Result<Data, CommandError>, sizes: [URL: Int64] = [:]) async throws -> [Finding] {
        try await section(result, sizes: sizes).findings
    }

    private func usage() throws -> Result<Data, CommandError> {
        .success(try Fixture.data("docker-system-df", "jsonl"))
    }

    @Test func runningDockerNestsUsageUnderDiskImage() async throws {
        let result = try await findings(try usage(), sizes: [diskImage: 30_000_000_000])
        let image = try #require(result.first)
        let contents = try #require(image.children)

        #expect(result.count == 1)
        #expect(image.title == "Віртуальний диск Docker")
        #expect(image.size == 30_000_000_000)
        #expect(image.reclaimable == 6_390_000_000)
        #expect(image.paths == [diskImage])
        #expect(contents.map(\.title) == ["Образи", "Контейнери", "Томи", "Кеш збірки"])

        #expect(contents.map(\.subtitle) == [
            "14 шт., використовується 6", "9 шт., запущено 0", "5 шт., підключено 2", "120 шт., використовується 0",
        ])

        #expect(contents.map(\.safety) == [.review, .review, .risky, .safe])
        #expect(contents.map(\.reclaimable) == [3_200_000_000, 850_000_000, 240_000_000, 2_100_000_000])
        #expect(contents.allSatisfy { $0.scanner == .disk && $0.category == .docker && $0.group == "Docker" })
        let docker = Owner.apps([Owner.App(name: "Docker", bundleID: "com.docker.docker")])

        #expect(([image] + contents).allSatisfy { $0.owner == docker })
    }

    @Test func runningDockerWithoutDiskImageSumsContents() async throws {
        let image = try #require(try await findings(try usage()).first)

        #expect(image.size == 20_350_000_000)
        #expect(image.paths.isEmpty)
        #expect(image.children?.count == 4)
    }

    @Test func notInstalledWithoutDiskImageGivesNothing() async throws {
        #expect(try await findings(.failure(.notInstalled)).isEmpty)
    }

    @Test func notInstalledWithDiskImageShowsIt() async throws {
        let result = try await findings(.failure(.notInstalled), sizes: [diskImage: 87_800_000_000])

        #expect(result.map(\.size) == [87_800_000_000])
        #expect(result.first?.children == nil)
    }

    @Test func stoppedDockerShowsDiskImageWithoutBreakdown() async throws {
        let failure = CommandError.failed(status: 1, message: "Cannot connect to the Docker daemon")
        let result = try await findings(.failure(failure), sizes: [diskImage: 64_000_000_000])

        #expect(result.count == 1)
        #expect(result.first?.size == 64_000_000_000)
        #expect(result.first?.reclaimable == nil)
        #expect(result.first?.children == nil)
        #expect(result.first?.safety == .risky)
    }

    @Test func skippedReasonTellsWhyThereIsNoBreakdown() async throws {
        let stopped = CommandError.failed(status: 1, message: "Cannot connect to the Docker daemon")

        #expect(try await section(try usage()).skipped == nil)
        #expect(try await section(.failure(.notInstalled)).skipped == "Команду docker не знайдено")
        let reason = try await section(.failure(stopped)).skipped

        #expect(reason == "Docker не відповідає, можливо, Docker Desktop не запущено")
    }

    @Test func failedCommandWithoutDiskImageGivesNothing() async throws {
        #expect(try await findings(.failure(.timedOut)).isEmpty)
    }
}
