import Core
import Foundation

public struct ScanArchive: Codable, Sendable {
    public let date: Date
    public let duration: Duration?
    public let completed: [ScannerID: Bool]
    public let findings: [Finding]
    public let coverage: [DiskCategory: CoverageState]
    public let unreadable: [ScannerID: [UnreadablePath]]

    public init(
        date: Date,
        duration: Duration?,
        completed: [ScannerID: Bool],
        findings: [Finding],
        coverage: [DiskCategory: CoverageState],
        unreadable: [ScannerID: [UnreadablePath]]
    ) {
        self.date = date
        self.duration = duration
        self.completed = completed
        self.findings = findings
        self.coverage = coverage
        self.unreadable = unreadable
    }

    public func missing(in files: any FileReading) -> Set<Finding.ID> {
        let leaves = findings.filter { $0.scanner != .memory }.flatMap { $0.children ?? [$0] }

        let gone = leaves.filter { finding in
            !finding.paths.isEmpty && finding.paths.allSatisfy { files.identity(of: $0) == nil }
        }

        return Set(gone.map(\.id))
    }
}
