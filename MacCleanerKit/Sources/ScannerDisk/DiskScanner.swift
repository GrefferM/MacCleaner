import Core
import Foundation

public struct DiskScanner: Scanning {
    public let id = ScannerID.disk

    private let docker: DockerFindings

    public init(files: any FileReading, runner: any ProcessRunning, home: URL = .homeDirectory) {
        docker = DockerFindings(files: files, runner: runner, home: home)
    }

    public func scan() -> AsyncThrowingStream<ScanEvent, any Error> {
        let docker = docker

        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    continuation.yield(.progress(path: "Docker", fraction: nil))

                    for finding in try await docker.collect() {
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
