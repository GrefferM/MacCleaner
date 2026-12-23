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
        .scan("/System/Library", collect: collect)
    }

    @concurrent
    private func collect() async throws -> [Finding] {
        async let processes = runner.text(.processes)
        async let spotlight = runner.text(.spotlightStatus)

        let snapshot = SystemSnapshot(
            files: files,
            home: home,
            processes: RunningProcess.parse(await processes),
            spotlight: await spotlight
        )

        return try await settings.collect(snapshot)
    }
}
