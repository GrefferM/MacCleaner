import Core
import Foundation
import Inventory

public struct InstalledScanner: Scanning {
    public let id = ScannerID.installed

    private let files: any FileReading
    private let homebrew: HomebrewFindings

    public init(files: any FileReading, home: URL = .homeDirectory) {
        self.files = files
        homebrew = HomebrewFindings(files: files, home: home)
    }

    public func scan() -> AsyncThrowingStream<ScanEvent, any Error> {
        let scanner = self

        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    continuation.yield(.progress(path: Homebrew.prefixes[0].path(percentEncoded: false), fraction: nil))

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
        try await homebrew.collect(Homebrew(files: files))
    }
}
