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
    private let packages: PackageFindings
    private let commandLineTools: CommandLineTools
    private let outside: OutsideFindings
    private let apps: AppsFindings
    private let claimed: [URL]
    private let runner: any ProcessRunning

    public init(files: any FileReading, runner: any ProcessRunning, home: URL = .homeDirectory) {
        self.files = files
        self.runner = runner
        homebrew = HomebrewFindings(files: files, home: home)
        pip = PipFindings(files: files, home: home)
        npm = NpmFindings(files: files, home: home)
        tools = ToolFindings(files: files, home: home)
        packages = PackageFindings(files: files, home: home)
        commandLineTools = CommandLineTools(files: files)
        outside = OutsideFindings(files: files, home: home)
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
        async let installed = tools.collect()
        async let receipts = PackageReceipt.all(runner: runner)
        async let apple = commandLineTools.collect()

        let pkgs = try await packages.collect(await receipts)
        let scripts = try await outside.collect(receipts: await receipts, claimed: claimed)
        let managed = try await brew + pkgs
        let installers = await receipts.flatMap { [$0.root] + $0.paths }
        let known = Set((managed.flatMap(\.paths) + installers).filter { $0.pathExtension == "app" }.map(\.components))
        let programs = try await apps.collect(skipping: known)

        return try await programs + managed + pip.collect() + globals + installed + scripts + apple
    }
}
