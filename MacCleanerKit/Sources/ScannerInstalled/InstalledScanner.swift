import Core
import Foundation
import Inventory

public struct InstalledScanner: Scanning {
    public let id = ScannerID.installed

    private let files: any FileReading
    private let homebrew: HomebrewFindings
    private let pip: PipFindings
    private let npm: NpmFindings
    private let tools: ToolFindings

    public init(files: any FileReading, home: URL = .homeDirectory) {
        self.files = files
        homebrew = HomebrewFindings(files: files, home: home)
        pip = PipFindings(files: files, home: home)
        npm = NpmFindings(files: files, home: home)
        tools = ToolFindings(files: files, home: home)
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
        async let brew = homebrew.collect(Homebrew(files: files))
        async let packages = npm.collect()
        async let installed = tools.collect()

        return try await brew + pip.collect() + packages + installed
    }
}
