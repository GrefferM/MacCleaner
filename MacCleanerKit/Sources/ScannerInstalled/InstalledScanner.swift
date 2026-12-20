import Core
import Foundation
import Inventory

public struct InstalledScanner: Scanning {
    public let id = ScannerID.installed

    private let files: any FileReading
    private let runner: any ProcessRunning
    private let homebrew: HomebrewFindings
    private let pip: PipFindings
    private let npm: NpmFindings
    private let goFindings: GoFindings
    private let uvFindings: UvFindings
    private let packages: PackageFindings
    private let outside: OutsideFindings
    private let commandLineTools: CommandLineTools
    private let apps: AppsFindings
    private let claimed: [URL]

    public init(files: any FileReading, runner: any ProcessRunning, home: URL = .homeDirectory) {
        self.files = files
        self.runner = runner
        homebrew = HomebrewFindings(files: files, home: home)
        pip = PipFindings(files: files, home: home)
        npm = NpmFindings(files: files, home: home)
        goFindings = GoFindings(files: files, home: home)
        uvFindings = UvFindings(files: files, home: home)
        packages = PackageFindings(files: files, home: home)
        outside = OutsideFindings(files: files, home: home)
        commandLineTools = CommandLineTools(files: files)
        apps = AppsFindings(files: files, home: home)
        claimed = [home.appending(path: "go/bin"), UvPythons.root(home: home).deletingLastPathComponent()]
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
        async let globals = npm.collect()
        async let goTools = goFindings.collect()
        async let uvTools = uvFindings.collect()
        async let apple = commandLineTools.collect()

        let receipts = await PackageReceipt.all(runner: runner)
        let managed = try await brew + packages.collect(receipts)
        let scripts = try await outside.collect(receipts: receipts, claimed: claimed)
        let programs = try await apps.collect(skipping: Self.apps(of: managed, receipts: receipts))

        return try await programs + managed + pip.collect() + globals + goTools + uvTools + scripts + apple
    }

    private static func apps(of findings: [Finding], receipts: [PackageReceipt]) -> Set<[String]> {
        let paths = findings.flatMap(\.paths) + receipts.flatMap { [$0.root] + $0.paths }

        return Set(paths.filter { $0.pathExtension == "app" }.map(\.components))
    }
}
