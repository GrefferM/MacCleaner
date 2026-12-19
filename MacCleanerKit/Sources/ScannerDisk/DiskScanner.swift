import Core
import Foundation

public struct DiskScanner: Scanning {
    private enum Section: CaseIterable {
        case docker
        case xcode
        case caches
        case node
        case apps
        case other

        var label: String {
            switch self {
            case .docker: "Docker"
            case .xcode: "Xcode"
            case .caches: "~/Library/Caches"
            case .node: "node_modules"
            case .apps: "/Applications"
            case .other: String(localized: .otherGroup)
            }
        }
    }

    public let id = ScannerID.disk

    private let docker: DockerFindings
    private let xcode: XcodeFindings
    private let ide: IDEFindings
    private let packages: PackageCaches
    private let caches: CacheFindings
    private let node: NodeModulesFindings
    private let apps: AppFindings
    private let other: OtherFindings

    public init(files: any FileReading, runner: any ProcessRunning, home: URL = .homeDirectory) {
        docker = DockerFindings(files: files, runner: runner, home: home)
        xcode = XcodeFindings(files: files, home: home)
        ide = IDEFindings(files: files, home: home)
        packages = PackageCaches(runner: runner, home: home)
        caches = CacheFindings(files: files, home: home)
        node = NodeModulesFindings(files: files, home: home)
        apps = AppFindings(files: files, home: home)
        other = OtherFindings(files: files, home: home)
    }

    public func scan() -> AsyncThrowingStream<ScanEvent, any Error> {
        let scanner = self

        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await scanner.run(continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func run(_ continuation: AsyncThrowingStream<ScanEvent, any Error>.Continuation) async throws {
        var running = Section.allCases

        continuation.yield(.progress(path: Self.label(running), fraction: nil))

        try await withThrowingTaskGroup(of: (Section, [Finding]).self) { group in
            for section in Section.allCases {
                group.addTask { (section, try await collect(section)) }
            }

            for try await (section, findings) in group {
                for finding in findings {
                    continuation.yield(.finding(finding))
                }

                running.removeAll { $0 == section }

                if !running.isEmpty {
                    continuation.yield(.progress(path: Self.label(running), fraction: nil))
                }
            }
        }
    }

    @concurrent
    private func collect(_ section: Section) async throws -> [Finding] {
        switch section {
        case .docker:
            return try await docker.collect()
        case .xcode:
            return try await xcode.collect()
        case .node:
            return try await node.collect()
        case .apps:
            return try await apps.collect()
        case .other:
            return try await other.collect()
        case .caches:
            async let reported = packages.collect()

            let editors = try await ide.collect()

            var caches = caches
            caches.claimed = editors.flatMap { ($0.children ?? []).flatMap(\.paths) }
            caches.reported = await reported

            return editors + (try await caches.collect())
        }
    }

    private static func label(_ sections: [Section]) -> String {
        sections.map(\.label).joined(separator: ", ")
    }
}
