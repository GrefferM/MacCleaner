import Core
import Foundation

public struct DiskScanner: Scanning {
    private enum Section: CaseIterable {
        case docker
        case xcode
        case caches
        case node
        case apps
        case agents
        case other

        var label: String {
            switch self {
            case .docker: "Docker"
            case .xcode: "Xcode"
            case .caches: "~/Library/Caches"
            case .node: "node_modules"
            case .apps: "/Applications"
            case .agents: String(localized: .agentsGroup)
            case .other: String(localized: .otherGroup)
            }
        }

        var categories: [DiskCategory] {
            switch self {
            case .docker: [.docker]
            case .xcode: [.xcode]
            case .caches: [.caches, .ide]
            case .node: [.node]
            case .apps: [.apps]
            case .agents: [.agents]
            case .other: [.other]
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
    private let agents: AgentFindings
    private let other: OtherFindings

    public init(files: any FileReading, runner: any ProcessRunning, home: URL = .homeDirectory) {
        docker = DockerFindings(files: files, runner: runner, home: home)
        xcode = XcodeFindings(files: files, runner: runner, home: home)
        ide = IDEFindings(files: files, home: home)
        packages = PackageCaches(runner: runner, home: home)
        caches = CacheFindings(files: files, home: home)
        node = NodeModulesFindings(files: files, home: home)
        apps = AppFindings(files: files, home: home)
        agents = AgentFindings(files: files, runner: runner, home: home)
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

        try await withThrowingTaskGroup(of: (Section, Result<SectionResult, any Error>).self) { group in
            for section in Section.allCases {
                group.addTask { (section, try await attempt(section)) }
            }

            for try await (section, result) in group {
                for event in Self.events(section, result) {
                    continuation.yield(event)
                }

                running.removeAll { $0 == section }

                if !running.isEmpty {
                    continuation.yield(.progress(path: Self.label(running), fraction: nil))
                }
            }
        }
    }

    private func attempt(_ section: Section) async throws -> Result<SectionResult, any Error> {
        do {
            return .success(try await collect(section))
        } catch let error as CancellationError {
            throw error
        } catch {
            return .failure(error)
        }
    }

    @concurrent
    private func collect(_ section: Section) async throws -> SectionResult {
        switch section {
        case .docker:
            return try await docker.collect()
        case .xcode:
            return SectionResult(try await xcode.collect())
        case .node:
            return SectionResult(try await node.collect())
        case .apps:
            return SectionResult(try await apps.collect())
        case .agents:
            return SectionResult(try await agents.collect())
        case .other:
            return SectionResult(try await other.collect())
        case .caches:
            async let reported = packages.collect()

            let editors = try await ide.collect()

            var caches = caches
            caches.claimed = editors.flatMap { ($0.children ?? []).flatMap(\.paths) }
            caches.reported = await reported

            return SectionResult(editors + (try await caches.collect()))
        }
    }

    private static func events(_ section: Section, _ result: Result<SectionResult, any Error>) -> [ScanEvent] {
        switch result {
        case let .success(outcome):
            let state = outcome.skipped.map(CoverageState.skipped) ?? .checked

            return outcome.findings.map(ScanEvent.finding) + section.categories.map { .coverage(Coverage($0, state)) }
        case let .failure(error):
            return section.categories.map { .coverage(Coverage($0, .failed(error.localizedDescription))) }
        }
    }

    private static func label(_ sections: [Section]) -> String {
        sections.map(\.label).joined(separator: ", ")
    }
}
