import Core
import Foundation
import Inventory

public struct LeftoversScanner: Scanning {
    public let id = ScannerID.leftovers

    private let runner: any ProcessRunning
    private let missingApps: MissingAppFindings
    private let brokenLinks: BrokenLinkFindings
    private let folders: EmptyFolderFindings
    private let receipts: ReceiptFindings
    private let duplicates: DuplicateAppFindings
    private let configs: OrphanConfigFindings

    public init(
        files: any FileReading,
        runner: any ProcessRunning,
        apps: any BundleLookup,
        home: URL = .homeDirectory
    ) {
        self.runner = runner
        missingApps = MissingAppFindings(files: files, apps: apps, home: home)
        brokenLinks = BrokenLinkFindings(files: files, home: home)
        folders = EmptyFolderFindings(files: files, home: home)
        receipts = ReceiptFindings(files: files, home: home)
        duplicates = DuplicateAppFindings(files: files, home: home)
        configs = OrphanConfigFindings(files: files, home: home)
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
        async let apps = missingApps.collect()
        async let copies = duplicates.collect()
        async let installers = PackageReceipt.all(runner: runner)

        let empty = try await receipts.collect(await installers)
        let removed = try await apps
        let orphans = try await configs.collect(missing: removed)

        return try await removed + orphans + copies + brokenLinks.collect() + folders.collect() + empty
    }
}
