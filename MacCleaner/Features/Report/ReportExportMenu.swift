import SwiftUI

struct ReportExportMenu: View {
    let rows: [ReportRow]

    @State private var document: ReportDocument?
    @State private var format = ReportFormat.markdown
    @State private var failure: String?

    var body: some View {
        Menu {
            ForEach(ReportFormat.allCases, id: \.self) { format in
                Button(String(localized: format.title)) { prepare(format) }
            }
        } label: {
            Label(String(localized: .reportExport), systemImage: "square.and.arrow.up")
        }
        .fixedSize()
        .disabled(rows.isEmpty)
        .fileExporter(
            isPresented: Binding { document != nil } set: { if !$0 { document = nil } },
            document: document,
            contentType: format.contentType,
            defaultFilename: String(localized: .reportExportFilename)
        ) { result in
            if case let .failure(error) = result {
                failure = error.localizedDescription
            }
        }
        .alert(
            String(localized: .reportExportFailed),
            isPresented: Binding { failure != nil } set: { if !$0 { failure = nil } }
        ) {
            Button(String(localized: .actionOk)) {}
        } message: {
            Text(failure ?? "")
        }
    }

    private func prepare(_ format: ReportFormat) {
        do {
            self.format = format
            document = ReportDocument(data: try format.render(rows, at: .now))
        } catch {
            failure = error.localizedDescription
        }
    }
}
