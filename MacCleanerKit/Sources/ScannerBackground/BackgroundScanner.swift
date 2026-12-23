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
        .scan("launchd", collect: collect)
    }

    @concurrent
    private func collect() async -> [Finding] {
        async let list = runner.text(.launchctlList)
        async let disabled = runner.text(.launchctlDisabled)
        async let systemDisabled = runner.text(.launchctlSystemDisabled)
        async let processes = runner.text(.processes)

        let status = LaunchStatus.parse(list: await list, disabled: await disabled, processes: await processes)

        let system = LaunchStatus.parse(list: "", disabled: await systemDisabled, processes: await processes)

        return findings.collect(status: status, system: system)
    }
}
