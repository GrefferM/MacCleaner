import Foundation
import UniformTypeIdentifiers

enum ReportFormat: CaseIterable {
    case markdown
    case json

    var title: LocalizedStringResource {
        switch self {
        case .markdown: .reportExportMarkdown
        case .json: .reportExportJson
        }
    }

    var contentType: UTType {
        switch self {
        case .markdown: UTType(filenameExtension: "md", conformingTo: .plainText) ?? .plainText
        case .json: .json
        }
    }

    func render(_ rows: [ReportRow], at date: Date) throws -> Data {
        switch self {
        case .markdown: Data(MarkdownReport(rows: rows, date: date).text.utf8)
        case .json: try JSONReport(rows: rows, date: date).data()
        }
    }
}
