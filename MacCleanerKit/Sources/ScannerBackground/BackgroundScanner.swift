import Core
import Foundation

public struct BackgroundScanner: Scanning {
    public let id = ScannerID.background

    private let runner: any ProcessRunning
    private let findings: BackgroundFindings

    public init(files: any FileReading, runner: any ProcessRunning, home: URL = .homeDirectory) {
        self.runner = runner
        findings = BackgroundFindings(files: files, home: home)
    }

    public func scan() -> AsyncThrowingStream<ScanEvent, any Error> {
        let scanner = self

        return AsyncThrowingStream { continuation in
            let task = Task {
                continuation.yield(.progress(path: "launchd", fraction: nil))

                for finding in await scanner.collect() {
                    continuation.yield(.finding(finding))
                }

                continuation.finish()
            }

            continuation.onTermination = { _ in task.cancel() }
        }
    }

    @concurrent
    private func collect() async -> [Finding] {
        async let list = text(.launchctlList)
        async let disabled = text(.launchctlDisabled)
        async let systemDisabled = text(.launchctlSystemDisabled)
        async let processes = text(.processes)

        let status = LaunchStatus.parse(list: await list, disabled: await disabled, processes: await processes)

        let system = LaunchStatus.parse(list: "", disabled: await systemDisabled, processes: await processes)

        return findings.collect(status: status, system: system)
    }

    private func text(_ command: AllowedCommand) async -> String {
        guard let output = try? await runner.run(command) else { return "" }

        return String(bytes: output.stdout, encoding: .utf8) ?? ""
    }
}
