@testable import Cleanup
import Core
import Foundation
import Testing
import TestSupport

struct ServiceRunnerTests {
    private static let label = "com.vendor.agent"

    private func service(_ plist: URL, _ domain: LaunchService.Domain = .user) throws -> LaunchService {
        try #require(LaunchService(label: Self.label, plist: plist, domain: domain))
    }

    private func runner(_ process: LaunchctlProcess) -> ServiceRunner {
        ServiceRunner(
            reader: process,
            launcher: process,
            files: ReadOnlyFS(),
            interval: .milliseconds(1),
            attempts: 3
        )
    }

    @Test func disablesAndEnables() async throws {
        let home = try TemporaryDirectory()
        let service = try service(home.file("Library/LaunchAgents/com.vendor.agent.plist", bytes: 1))
        let runner = runner(LaunchctlProcess(label: Self.label))

        try await runner.disable(service)
        #expect(try await runner.disabledLabels() == [Self.label])

        try await runner.enable(service)
        #expect(try await runner.disabledLabels().isEmpty)
    }

    @Test func disablesWhatIsNotRunning() async throws {
        let service = try service(URL(filePath: "/a.plist"))

        try await runner(LaunchctlProcess(label: Self.label, isLoaded: false)).disable(service)
    }

    @Test func reportsAgentThatKeepsRunning() async throws {
        let service = try service(URL(filePath: "/a.plist"))
        let process = LaunchctlProcess(label: Self.label, isStubborn: true)

        await #expect(throws: CleanupObstacle.tool("Boot-out failed")) { try await runner(process).disable(service) }
    }

    @Test func neverTouchesSystemDomainOrMissingPlist() async throws {
        let process = LaunchctlProcess(label: Self.label)
        let plist = URL(filePath: "/nonexistent.plist")

        await #expect(throws: CleanupObstacle.unsupported) {
            try await runner(process).disable(service(plist, .system))
        }

        await #expect(throws: CleanupObstacle.missing) { try await runner(process).enable(service(plist)) }
    }

    @Test func showsExactCommands() throws {
        let plist = URL(filePath: "/Library/LaunchDaemons/com.vendor agent.plist")
        let daemon = try service(plist, .system)

        #expect(ServiceCommand.disable(daemon).commandLine
            == "sudo launchctl disable system/com.vendor.agent && sudo launchctl bootout system/com.vendor.agent")
        #expect(ServiceCommand.enable(daemon).commandLine.hasSuffix(
            "bootstrap system '/Library/LaunchDaemons/com.vendor agent.plist'"
        ))
        #expect(LaunchService(label: "-a", plist: plist, domain: .user) == nil)
        #expect(LaunchService(label: "a/b", plist: plist, domain: .user) == nil)
    }
}
