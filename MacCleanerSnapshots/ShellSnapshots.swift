@testable import MacCleaner
import Testing

@Suite(.serialized)
struct ShellSnapshots {
    @Test func overview() async throws {
        try await Snapshot.record("shell-overview", content: ShellFixture.shell(.overview))
    }

    @Test func overviewWithoutAccess() async throws {
        try await Snapshot.record(
            "shell-overview-no-access",
            content: ShellFixture.shell(.overview, hasFullDiskAccess: false)
        )
    }

    @Test func disk() async throws {
        try await Snapshot.record("shell-disk", content: ShellFixture.shell(.disk))
    }

    @Test func installed() async throws {
        try await Snapshot.record("shell-installed", content: ShellFixture.shell(.installed))
    }

    @Test func leftovers() async throws {
        try await Snapshot.record("shell-leftovers", content: ShellFixture.shell(.leftovers))
    }

    @Test func background() async throws {
        try await Snapshot.record("shell-background", content: ShellFixture.shell(.background))
    }

    @Test func system() async throws {
        try await Snapshot.record("shell-system", content: ShellFixture.shell(.system))
    }

    @Test func report() async throws {
        try await Snapshot.record("shell-report", content: ShellFixture.shell(.report))
    }

    @Test func minimumWindow() async throws {
        try await Snapshot.record("shell-disk", size: Snapshot.minimumSize, content: ShellFixture.shell(.disk))
    }
}
