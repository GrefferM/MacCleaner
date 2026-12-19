import Core
import Foundation

public struct DiskScanner: Scanning {
    public let id = ScannerID.disk

    private let docker: DockerFindings
    private let xcode: XcodeFindings
    private let packages: PackageCaches
    private let caches: CacheFindings

    public init(files: any FileReading, runner: any ProcessRunning, home: URL = .homeDirectory) {
        docker = DockerFindings(files: files, runner: runner, home: home)
        xcode = XcodeFindings(files: files, home: home)
        packages = PackageCaches(runner: runner, home: home)
        caches = CacheFindings(files: files, home: home)
    }

    public func scan() -> AsyncThrowingStream<ScanEvent, any Error> {
        let docker = docker
        let xcode = xcode
        let packages = packages
        let caches = caches

        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    async let reported = packages.collect()

                    continuation.yield(.progress(path: "Docker", fraction: nil))

                    for finding in try await docker.collect() {
                        continuation.yield(.finding(finding))
                    }

                    continuation.yield(.progress(path: "~/Library/Developer", fraction: nil))

                    for finding in try xcode.collect() {
                        continuation.yield(.finding(finding))
                    }

                    continuation.yield(.progress(path: "~/Library/Caches", fraction: nil))

                    var reportedCaches = caches
                    reportedCaches.reported = await reported

                    for finding in try reportedCaches.collect() {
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
}
