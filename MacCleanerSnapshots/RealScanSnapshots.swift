import Core
import Foundation
@testable import MacCleaner
import ScannerInstalled
import ScannerLeftovers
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
    func system() async throws {
        let files = ReadOnlyFS()
        let findings = try await collect(SystemScanner(files: files, runner: ProcessRunner(files: files)))

        try write(findings, name: "real-system")

        let shell = ShellFixture.shell(.system, scanners: [StubScanner(id: .system, findings: findings)])

        try await Snapshot.record("real-system", size: Self.size, settle: .seconds(3), content: shell)
    }

    private func collect(_ scanner: some Scanning) async throws -> [Finding] {
        var findings: [Finding] = []

        for try await event in scanner.scan() {
            if case let .finding(finding) = event {
                findings.append(finding)
            }
        }

        return findings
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
