import Core
import Foundation

public struct LeftoversScanner: Scanning {
    public let id = ScannerID.leftovers

    private let missingApps: MissingAppFindings

    public init(files: any FileReading, apps: any BundleLookup, home: URL = .homeDirectory) {
        missingApps = MissingAppFindings(files: files, apps: apps, home: home)
    }

    public func scan() -> AsyncThrowingStream<ScanEvent, any Error> {
        let scanner = self

        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    continuation.yield(.progress(path: "~/Library", fraction: nil))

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
        try await missingApps.collect()
    }
}
