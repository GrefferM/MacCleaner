import Core
import Foundation

struct MarkdownReport {
    let rows: [ReportRow]
    let date: Date

    var text: String {
        let findings = rows.map(\.finding)
        let header = [
            "# \(String(localized: .reportExportTitle))",
            "",
            String(localized: .reportExportDate(date: date.formatted(date: .long, time: .shortened))),
            String(localized: .reportExportSummary(count: rows.count, size: findings.reclaimableBytes.fileSize)),
        ]

        let sections = ScannerID.allCases.compactMap { id -> [String]? in
            let part = rows.filter { $0.finding.scanner == id }

            guard !part.isEmpty else { return nil }

            let title = "## \(String(localized: Screen(id).title))"

            return ["", title, "", columns, "| --- | --- | --- | --- | --- | --- |"] + part.map(line)
        }

        return (header + sections.flatMap(\.self)).joined(separator: "\n") + "\n"
    }

    private var columns: String {
        let titles: [LocalizedStringResource] = [
            .columnFinding, .reportExportPath, .columnOrigin, .columnAmount, .columnSafety, .reportExportReason,
        ]

        return "| " + titles.map { String(localized: $0) }.joined(separator: " | ") + " |"
    }

    private func line(_ row: ReportRow) -> String {
        let path = row.finding.paths.map(\.displayPath).joined(separator: ", ")
        let cells = [
            row.title, path, row.origin, row.amountText, String(localized: row.finding.safety.title),
            row.finding.safetyReason,
        ]

        return "| " + cells.map(escape).joined(separator: " | ") + " |"
    }

    private func escape(_ text: String) -> String {
        text.replacing("|", with: "\\|").replacing("\n", with: " ")
    }
}
