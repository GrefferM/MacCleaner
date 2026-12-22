import Core
import Foundation
@testable import MacCleaner
import Testing

@Suite(.serialized)
struct ShellSnapshots {
    @Test func overview() async throws {
        try await Snapshot.record("shell-overview", content: ShellFixture.shell(.overview))
    }

    @Test func overviewWithoutAccess() async throws {
        try await Snapshot.record(
            "shell-overview-no-access",
            content: ShellFixture.shell(.overview, hasFullDiskAccess: false)
        )
    }

    @Test func overviewScanning() async throws {
        let scanner = PendingScanner(
            id: .disk,
            findings: SampleFindings.docker,
            path: "~/Library/Containers/com.docker.docker",
            fraction: 0.62
        )

        try await Snapshot.record(
            "shell-overview-scanning",
            content: ShellFixture.shell(.overview, hasFullDiskAccess: false, scanners: [scanner])
        )
    }

    @Test func overviewScanned() async throws {
        let scanner = StubScanner(id: .disk, findings: SampleFindings.docker, coverage: [Coverage(.docker, .checked)])

        try await Snapshot.record(
            "shell-overview-scanned",
            content: ShellFixture.shell(.overview, scanners: [scanner])
        )
    }

    @Test func overviewDockerStopped() async throws {
        let scanner = StubScanner(
            id: .disk,
            findings: SampleFindings.dockerStopped,
            coverage: [
                Coverage(.docker, .skipped("Docker не відповідає, можливо, Docker Desktop не запущено")),
                Coverage(.caches, .checked),
                Coverage(.ide, .checked),
                Coverage(.node, .failed("~/Projects недоступна")),
            ]
        )

        try await Snapshot.record(
            "shell-overview-docker-stopped",
            content: ShellFixture.shell(.overview, scanners: [scanner])
        )
    }

    @Test func diskDockerStopped() async throws {
        let scanner = StubScanner(id: .disk, findings: SampleFindings.dockerStopped)

        try await Snapshot.record(
            "shell-disk-docker-stopped",
            content: ShellFixture.shell(.disk, scanners: [scanner])
        )
    }

    @Test func disk() async throws {
        try await Snapshot.record("shell-disk", content: ShellFixture.shell(.disk))
    }

    @Test func diskWithFindings() async throws {
        let scanner = StubScanner(id: .disk, findings: SampleFindings.docker + SampleFindings.developer)

        try await Snapshot.record("shell-disk-findings", content: ShellFixture.shell(.disk, scanners: [scanner]))
    }

    @Test func diskFiltered() async throws {
        let scanner = StubScanner(id: .disk, findings: SampleFindings.docker + SampleFindings.developer)
        let shell = ShellFixture.shell(.disk, scanners: [scanner], filter: .safe)

        try await Snapshot.record("shell-disk-filtered", content: shell)
    }

    @Test func diskSearched() async throws {
        let scanner = StubScanner(id: .disk, findings: SampleFindings.docker + SampleFindings.developer)
        let shell = ShellFixture.shell(.disk, scanners: [scanner], search: "swift")

        try await Snapshot.record("shell-disk-searched", content: shell)
    }

    @Test func overviewSearchedNothing() async throws {
        let scanner = StubScanner(id: .disk, findings: SampleFindings.docker)
        let shell = ShellFixture.shell(.overview, scanners: [scanner], search: "postgres")

        try await Snapshot.record("shell-overview-searched-nothing", content: shell)
    }

    @Test func backgroundWithFindings() async throws {
        let scanner = StubScanner(id: .background, findings: SampleFindings.background)

        let shell = ShellFixture.shell(.background, scanners: [scanner])

        try await Snapshot.record("shell-background-findings", content: shell)
    }

    @Test func installedWithFindings() async throws {
        let scanner = StubScanner(id: .installed, findings: SampleFindings.installed)

        let shell = ShellFixture.shell(.installed, scanners: [scanner])

        try await Snapshot.record("shell-installed-findings", content: shell)
    }

    @Test(arguments: [CGSize(width: 1_250, height: 780), CGSize(width: 960, height: 620)])
    func installedFromEverySource(size: CGSize) async throws {
        let sources: [Source] = [.appBundle, .homebrew, .npm, .pip, .goInstall, .manualCopy]

        let findings = sources.flatMap { source in
            (1...20).map { index in
                Finding(
                    id: "\(source).\(index)",
                    scanner: .installed,
                    group: "\(source)",
                    title: "\(source) \(index)",
                    summary: "a",
                    category: source == .appBundle ? .apps : nil,
                    size: 1_000_000_000,
                    source: source,
                    proposal: SafetyProposal(.review, because: "a")
                )
            }
        }

        let shell = ShellFixture.shell(.installed, scanners: [StubScanner(id: .installed, findings: findings)])

        try await Snapshot.record("shell-installed-sources", size: size, settle: .seconds(6), content: shell)
    }

    @Test func installed() async throws {
        try await Snapshot.record("shell-installed", content: ShellFixture.shell(.installed))
    }

    @Test func leftoversWithFindings() async throws {
        let scanner = StubScanner(id: .leftovers, findings: SampleFindings.leftovers)

        let shell = ShellFixture.shell(.leftovers, scanners: [scanner])

        try await Snapshot.record("shell-leftovers-findings", content: shell)
    }

    @Test func leftovers() async throws {
        try await Snapshot.record("shell-leftovers", content: ShellFixture.shell(.leftovers))
    }

    @Test func background() async throws {
        try await Snapshot.record("shell-background", content: ShellFixture.shell(.background))
    }

    @Test func systemWithFindings() async throws {
        let scanner = StubScanner(id: .system, findings: SampleFindings.system)

        let shell = ShellFixture.shell(.system, scanners: [scanner])

        try await Snapshot.record("shell-system-findings", content: shell)
    }

    @Test func system() async throws {
        try await Snapshot.record("shell-system", content: ShellFixture.shell(.system))
    }

    @Test func report() async throws {
        try await Snapshot.record("shell-report", content: ShellFixture.shell(.report))
    }

    @Test func reportWithFindings() async throws {
        let shell = ShellFixture.shell(.report, scanners: Self.everything)

        try await Snapshot.record("shell-report-findings", content: shell)
    }

    @Test func reportMinimumWindow() async throws {
        let shell = ShellFixture.shell(.report, scanners: Self.everything)

        try await Snapshot.record("shell-report-findings", size: Snapshot.minimumSize, content: shell)
    }

    @Test func reportExport() throws {
        let rows = Self.everything.flatMap(\.findings).leaves.map(ReportRow.init)
        let date = Date(timeIntervalSince1970: 1_797_760_000)

        for format in ReportFormat.allCases {
            let text = try #require(String(bytes: try format.render(rows, at: date), encoding: .utf8))

            try Snapshot.record(text, name: "report-export", ext: format == .json ? "json" : "md")
        }
    }

    private static let everything = [
        StubScanner(id: .disk, findings: SampleFindings.docker + SampleFindings.developer),
        StubScanner(id: .installed, findings: SampleFindings.installed),
        StubScanner(id: .leftovers, findings: SampleFindings.leftovers),
        StubScanner(id: .background, findings: SampleFindings.background),
        StubScanner(id: .system, findings: SampleFindings.system),
    ]

    @Test func minimumWindow() async throws {
        try await Snapshot.record("shell-disk", size: Snapshot.minimumSize, content: ShellFixture.shell(.disk))
    }
}
