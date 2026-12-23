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
        let scanner = self

        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    for finding in try await scanner.collect() {
                        continuation.yield(.finding(finding))
                    }

                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in task.cancel() }
        }
    }

    @concurrent
    private func collect() async throws -> [Finding] {
        async let list = runner.run(.processTree)
        async let amounts = runner.run(.processMemory)

        let measured = ProcessMemory.parse(text((try? await amounts)?.stdout))
        let nodes = ProcessNode.parse(text(try await list.stdout)) { Footprint.bytes(of: $0) ?? measured[$0] }
        let tree = ProcessTree(nodes, responsible: ProcessOwnership.responsible)

        return MemoryFindings(apps: await apps.apps()).collect(tree)
    }

    private func text(_ data: Data?) -> String {
        data.flatMap { String(bytes: $0, encoding: .utf8) } ?? ""
    }
}
