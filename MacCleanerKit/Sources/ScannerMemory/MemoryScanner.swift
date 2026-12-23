import Core
import Foundation
import Monitor

public struct MemoryScanner: Scanning {
    public let id = ScannerID.memory

    private let runner: any ProcessRunning
    private let apps: any RunningAppLookup

    public init(runner: any ProcessRunning, apps: any RunningAppLookup) {
        self.runner = runner
        self.apps = apps
    }

    public func scan() -> AsyncThrowingStream<ScanEvent, any Error> {
        .scan("ps", collect: collect)
    }

    @concurrent
    private func collect() async throws -> [Finding] {
        async let list = runner.run(.processTree).text
        async let amounts = runner.text(.processMemory)

        let measured = ProcessMemory.parse(await amounts)
        let nodes = ProcessNode.parse(try await list) { Footprint.bytes(of: $0) ?? measured[$0] }
        let tree = ProcessTree(nodes, responsible: ProcessOwnership.responsible)

        return MemoryFindings(apps: await apps.apps()).collect(tree)
    }
}
