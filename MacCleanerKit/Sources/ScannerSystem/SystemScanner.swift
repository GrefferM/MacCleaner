import Core
import Foundation

public struct SystemScanner: Scanning {
    public let id = ScannerID.system

    private let files: any FileReading
    private let runner: any ProcessRunning
    private let home: URL
    private let settings: SystemFindings

    public init(files: any FileReading, runner: any ProcessRunning, home: URL = .homeDirectory) {
        self.files = files
        self.runner = runner
        self.home = home
        settings = SystemFindings(files: files)
    }

    public func scan() -> AsyncThrowingStream<ScanEvent, any Error> {
        let scanner = self

        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    continuation.yield(.progress(path: "/System/Library", fraction: nil))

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
        async let processes = text(.processes)
        async let spotlight = text(.spotlightStatus)

        let snapshot = SystemSnapshot(
            files: files,
            home: home,
            processes: RunningProcess.parse(await processes),
            spotlight: await spotlight
        )

        return try await settings.collect(snapshot)
    }

    private func text(_ command: AllowedCommand) async -> String {
        guard let output = try? await runner.run(command) else { return "" }

        return String(bytes: output.stdout, encoding: .utf8) ?? ""
    }
}
