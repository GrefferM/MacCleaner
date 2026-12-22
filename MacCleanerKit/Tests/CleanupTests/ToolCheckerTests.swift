@testable import Cleanup
import Core
import Foundation
import Testing

struct ToolCheckerTests {
    private let device = UUID()
    private let runtime = UUID()

    private func obstacle(_ command: CleanupCommand, state: String = "Shutdown") async -> CleanupObstacle? {
        let devices = #"{"devices":{"iOS-26-4":[{"udid":"\#(device)","state":"\#(state)"}]}}"#
        let runtimes = """
            {"a":{"identifier":"\(runtime)","runtimeIdentifier":"iOS-26-4","path":"/a","sizeBytes":1,\
            "deletable":true}}
            """

        do {
            let process = StubProcess(devices: devices, runtimes: runtimes)

            try await ToolChecker(reader: process, files: ReadOnlyFS()).check(command)

            return nil
        } catch {
            return error as? CleanupObstacle ?? .system("\(error)")
        }
    }

    @Test func allowsOnlyShutDownSimulators() async {
        #expect(await obstacle(.simulatorContents(device)) == nil)
        #expect(await obstacle(.simulatorRuntime([runtime])) == nil)
        #expect(await obstacle(.simulatorContents(device), state: "Booted") == .simulatorRunning)
        #expect(await obstacle(.simulatorRuntime([runtime]), state: "Booted") == .simulatorRunning)
    }

    @Test func noticesWhatIsAlreadyGone() async {
        #expect(await obstacle(.simulatorContents(UUID())) == .missing)
        #expect(await obstacle(.simulatorRuntime([UUID()])) == .missing)
    }
}
