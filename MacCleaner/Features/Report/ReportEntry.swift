import Core
import Foundation

struct ReportEntry: Encodable {
    let id: String
    let scanner: String
    let group: String
    let title: String
    let subtitle: String?
    let paths: [String]
    let size: Int64?
    let reclaimable: Int64?
    let cpuPercent: Double?
    let memoryBytes: Int64?
    let source: String
    let origin: String
    let status: String?
    let flags: [String]
    let safety: String
    let safetyReason: String

    init(_ row: ReportRow) {
        let finding = row.finding

        id = finding.id
        scanner = "\(finding.scanner)"
        group = finding.group
        title = finding.title
        subtitle = finding.subtitle
        paths = finding.paths.map { $0.path(percentEncoded: false) }
        size = finding.size
        reclaimable = finding.reclaimable
        cpuPercent = finding.load?.cpuPercent
        memoryBytes = finding.load?.memoryBytes
        source = "\(finding.source)"
        origin = row.origin
        status = finding.status
        flags = finding.flags.map { "\($0)" }.sorted()
        safety = "\(finding.safety)"
        safetyReason = finding.safetyReason
    }
}
