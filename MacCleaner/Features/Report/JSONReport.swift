import Foundation

struct JSONReport: Encodable {
    let generated: Date
    let findings: [ReportEntry]

    init(rows: [ReportRow], date: Date) {
        generated = date
        findings = rows.map(ReportEntry.init)
    }

    func data() throws -> Data {
        let encoder = JSONEncoder()

        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601

        return try encoder.encode(self)
    }
}
