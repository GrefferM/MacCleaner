import Cleanup
import Core
import Foundation
@testable import MacCleaner
import ScannerBackground
import ScannerDisk
import ScannerInstalled
import ScannerLeftovers
import ScannerMemory
import ScannerSystem
import Testing

struct RealScanSnapshots {
    nonisolated private static let isOn = ProcessInfo.processInfo.environment["REAL_SCAN"] != nil
    private static let size = CGSize(width: 1200, height: 1600)

    @Test(.enabled(if: isOn))
    func installed() async throws {
        let files = ReadOnlyFS()
        let findings = try await collect(InstalledScanner(files: files, runner: ProcessRunner(files: files)))

        try write(findings, name: "real-installed")

        for segment in InstalledSegment.allCases {
            let part = findings.filter(segment.matches)

            guard !part.isEmpty else { continue }

            let shell = ShellFixture.shell(.installed, scanners: [StubScanner(id: .installed, findings: part)])

            try await Snapshot.record("real-installed-\(segment)", size: Self.size, settle: .seconds(3), content: shell)
        }
    }

    @Test(.enabled(if: isOn))
    func leftovers() async throws {
        let files = ReadOnlyFS()
        let scanner = LeftoversScanner(files: files, runner: ProcessRunner(files: files), apps: LaunchServicesLookup())
        let findings = try await collect(scanner)

        try write(findings, name: "real-leftovers")

        let shell = ShellFixture.shell(.leftovers, scanners: [StubScanner(id: .leftovers, findings: findings)])

        try await Snapshot.record("real-leftovers", size: Self.size, settle: .seconds(3), content: shell)
    }

    @Test(.enabled(if: isOn))
    func overview() async throws {
        let files = ReadOnlyFS()
        let events = try await events(DiskScanner(files: files, runner: ProcessRunner(files: files)))
        let findings = events.compactMap { if case let .finding(finding) = $0 { finding } else { nil } }
        let coverage = events.compactMap { if case let .coverage(item) = $0 { item } else { nil } }

        try write(findings, name: "real-disk")

        let agents = try await collect(BackgroundScanner(files: files, runner: ProcessRunner(files: files)))
        let disk = StubScanner(id: .disk, findings: findings, coverage: coverage)
        let shell = ShellFixture.shell(.overview, scanners: [disk, StubScanner(id: .background, findings: agents)])

        try await Snapshot.record("real-overview", size: Self.size, settle: .seconds(8), content: shell)
    }

    @Test(.enabled(if: isOn))
    func agents() async throws {
        let files = ReadOnlyFS()
        let findings = try await collect(DiskScanner(files: files, runner: ProcessRunner(files: files)))
        let agents = findings.filter { $0.category == .agents }

        try write(agents.flatMap { [$0] + ($0.children ?? []) }, name: "real-agents")

        let shell = ShellFixture.shell(.disk, scanners: [StubScanner(id: .disk, findings: agents)], search: "~")

        try await Snapshot.record("real-agents", size: Self.size, settle: .seconds(5), content: shell)
    }

    @Test(.enabled(if: isOn))
    func report() async throws {
        let files = ReadOnlyFS()
        let runner = ProcessRunner(files: files)
        let scanners = RealScanners.all(files, runner)

        var stubs: [StubScanner] = []

        for scanner in scanners {
            stubs.append(StubScanner(id: scanner.id, findings: try await collect(scanner)))
        }

        let rows = stubs.flatMap(\.findings).leaves.map(ReportRow.init).sorted { $0.amount > $1.amount }
        let markdown = try #require(String(bytes: try ReportFormat.markdown.render(rows, at: .now), encoding: .utf8))

        try Snapshot.record(markdown, name: "real-report", ext: "md")

        let shell = ShellFixture.shell(.report, scanners: stubs)

        try await Snapshot.record("real-report", size: Self.size, settle: .seconds(8), content: shell)
    }

    @Test(.enabled(if: isOn))
    func cleanupPlan() async throws {
        let files = ReadOnlyFS()
        let runner = ProcessRunner(files: files)
        let journal = CleanupJournal(file: URL(filePath: "/nonexistent/cleanup.json"))
        let cleaner = CleanupRunner(
            files: files,
            trash: SystemTrash(),
            tools: ToolRunner(runner: runner, files: files),
            services: ServiceRunner(runner: runner, files: files),
            journal: journal
        )
        let found = try await collect(DiskScanner(files: files, runner: runner))
            + collect(LeftoversScanner(files: files, runner: runner, apps: LaunchServicesLookup()))
            + collect(InstalledScanner(files: files, runner: runner))
        let markable = found.leaves.filter { $0.markObstacle == nil }
        let plan = try await cleaner.plan(markable)

        let items = plan.items.map { ["\($0.safety)", "\($0.size)", $0.title, $0.place] }
        let refusals = plan.refusals.map { ["\($0.obstacle)", "", $0.title, $0.url?.displayPath ?? ""] }
        let blocked = found.leaves.compactMap { finding -> [String]? in
            guard case let .blocked(reason) = finding.removal else { return nil }

            return ["blocked", "", finding.title, reason]
        }
        let running = markable.compactMap { finding -> [String]? in
            let names = WorkspaceApps().names(of: finding.owner)

            return names.isEmpty ? nil : ["running", "", finding.title, names.joined(separator: ", ")]
        }

        try Snapshot.record(
            (items + refusals + blocked + running).map { $0.joined(separator: "\t") }.joined(separator: "\n"),
            name: "real-cleanup-plan"
        )
    }

    @Test(.enabled(if: isOn))
    func docker() async throws {
        let files = ReadOnlyFS()
        let runner = ProcessRunner(files: files)
        let endpoint = try await runner.run(.dockerEndpoint).stdout
        let volumes = try await runner.run(.dockerVolumes).stdout
        let found = try await collect(DiskScanner(files: files, runner: runner)).leaves

        let rows = found.filter { $0.category == .docker }.map {
            [$0.title, $0.subtitle ?? "", "\($0.reclaimable ?? -1)", "\($0.removal)"].joined(separator: "\t")
        }

        let usage = try await runner.run(.dockerSystemDF).stdout
        let disk = DockerDisk.url(home: .homeDirectory)
        let volume = try files.usage(of: .homeDirectory)

        let raw = ["\(try files.allocatedSize(of: disk).bytes)", "\(volume)"]
            + [usage, endpoint, volumes].map { String(bytes: $0, encoding: .utf8) ?? "" }

        try Snapshot.record((raw + rows).joined(separator: "\n"), name: "real-docker")
    }

    @Test(.enabled(if: isOn))
    func simulators() async throws {
        let files = ReadOnlyFS()
        let runner = ProcessRunner(files: files)
        let devices = try await runner.run(.simulators).stdout
        let runtimes = try await runner.run(.simulatorRuntimes).stdout
        let raw = [devices, runtimes].map { String(bytes: $0, encoding: .utf8) ?? "" }

        try Snapshot.record(raw.joined(separator: "\n=====\n"), name: "real-simulators")
    }

    @Test(.enabled(if: isOn))
    func background() async throws {
        let files = ReadOnlyFS()
        let found = try await collect(BackgroundScanner(files: files, runner: ProcessRunner(files: files)))

        let rows = found.map { finding in
            let command = switch finding.service {
            case let .agent(service), let .daemon(service): ServiceCommand.disable(service).commandLine
            case .loginItem: "login item"
            case .app: "app"
            case nil: "-"
            }

            return [finding.group, finding.title, "\(finding.safety)", finding.state.map { "\($0)" } ?? "", command]
                .joined(separator: "\t")
        }

        try Snapshot.record(rows.joined(separator: "\n"), name: "real-background")
    }

    @Test(.enabled(if: isOn))
    func apps() async throws {
        let files = ReadOnlyFS()
        let found = try await collect(InstalledScanner(files: files, runner: ProcessRunner(files: files)))

        let rows = found.filter { $0.category == .apps }.flatMap { app in
            ["## \(app.title)\t\(app.removal)"] + app.attachments.map {
                "\($0.safety)\t\($0.size)\t\($0.url.displayPath)"
            }
        }

        try Snapshot.record(rows.joined(separator: "\n"), name: "real-apps")
    }

    @Test(.enabled(if: isOn))
    func journal() async throws {
        let files = ReadOnlyFS()
        let file = URL.applicationSupportDirectory.appending(path: "Mac Cleaner/cleanup.json")
        let cleaner = CleanupRunner(
            files: files,
            trash: SystemTrash(),
            tools: ToolRunner(runner: ProcessRunner(files: files), files: files),
            services: ServiceRunner(runner: ProcessRunner(files: files), files: files),
            journal: CleanupJournal(file: file)
        )
        let present = try await cleaner.present()

        let lines = try await cleaner.entries().map { entry in
            [
                entry.date.formatted(.iso8601), entry.title, "\(entry.size)", "\(entry.state)",
                "inTrash=\(present.contains(entry.id))",
                "sameFileAtOriginal=\(entry.original.map { files.identity(of: $0) == entry.identity } ?? false)",
                "sizeNow=\(entry.original.flatMap { try? files.allocatedSize(of: $0).bytes } ?? -1)",
            ].joined(separator: "\t")
        }

        try Snapshot.record(lines.joined(separator: "\n"), name: "real-journal")
    }

    @Test(.enabled(if: isOn))
    func memory() async throws {
        let scanner = MemoryScanner(runner: ProcessRunner(files: ReadOnlyFS()), apps: WorkspaceAppLookup())
        let findings = try await collect(scanner)
        let lines = findings.map { "\($0.group)\t\($0.title)\t\($0.load?.memoryBytes ?? 0)\t\($0.status ?? "")" }

        try Snapshot.record(lines.joined(separator: "\n"), name: "real-memory")

        let shell = ShellFixture.shell(.memory, scanners: [StubScanner(id: .memory, findings: findings)])

        try await Snapshot.record("real-memory", settle: .seconds(3), content: shell)
    }

    @Test(.enabled(if: isOn))
    func system() async throws {
        let files = ReadOnlyFS()
        let findings = try await collect(SystemScanner(files: files, runner: ProcessRunner(files: files)))

        try write(findings, name: "real-system")

        let shell = ShellFixture.shell(.system, scanners: [StubScanner(id: .system, findings: findings)])

        try await Snapshot.record("real-system", size: Self.size, settle: .seconds(3), content: shell)
    }

    private func collect(_ scanner: some Scanning) async throws -> [Finding] {
        try await events(scanner).compactMap { if case let .finding(finding) = $0 { finding } else { nil } }
    }

    private func events(_ scanner: some Scanning) async throws -> [ScanEvent] {
        var events: [ScanEvent] = []

        for try await event in scanner.scan() {
            events.append(event)
        }

        return events
    }

    private func write(_ findings: [Finding], name: String) throws {
        let lines = findings.map { finding in
            [
                finding.group,
                finding.title,
                finding.subtitle ?? "",
                "\(finding.source)",
                finding.size.map(String.init) ?? "",
                finding.reclaimable.map(String.init) ?? "",
                "\(finding.safety)",
                finding.flags.map { "\($0)" }.sorted().joined(separator: ","),
                finding.paths.map { $0.path(percentEncoded: false) }.joined(separator: " "),
                finding.safetyReason,
                finding.facts.flatMap(\.facts).map { "\($0.label): \($0.value)" }.joined(separator: "; "),
            ].joined(separator: "\t")
        }

        try Snapshot.record(lines.joined(separator: "\n"), name: name)
    }
}
