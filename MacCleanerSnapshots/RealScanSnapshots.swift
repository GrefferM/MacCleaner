import Core
import Foundation
@testable import MacCleaner
import ScannerInstalled
import Testing

struct RealScanSnapshots {
    nonisolated private static let isOn = ProcessInfo.processInfo.environment["REAL_SCAN"] != nil
    private static let size = CGSize(width: 1200, height: 1600)

    private static let segments: [(String, Set<Source>)] = [
        ("homebrew", [.homebrew]),
        ("python", [.pip, .uvInstall]),
        ("npm", [.npm]),
        ("go", [.goInstall]),
        ("outside", [.curlScript, .pkgInstaller, .gitClone, .manualCopy, .system, .unknown]),
    ]

    @Test(.enabled(if: isOn))
    func installed() async throws {
        let findings = try await collect(InstalledScanner(files: ReadOnlyFS()))

        try write(findings, name: "real-installed")

        for (name, sources) in Self.segments {
            let part = findings.filter { sources.contains($0.source) }

            guard !part.isEmpty else { continue }

            let shell = ShellFixture.shell(.installed, scanners: [StubScanner(id: .installed, findings: part)])

            try await Snapshot.record("real-installed-\(name)", size: Self.size, settle: .seconds(3), content: shell)
        }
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
