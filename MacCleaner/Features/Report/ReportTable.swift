import Core
import SwiftUI

struct ReportTable: View {
    let rows: [ReportRow]
    @Binding var sortOrder: [KeyPathComparator<ReportRow>]
    let onOpen: (Finding) -> Void

    @State private var selection: ReportRow.ID?
    @Environment(\.searchQuery) private var query

    private static let subtitleGap: CGFloat = 2

    var body: some View {
        Table(rows, selection: $selection, sortOrder: $sortOrder) {
            TableColumn(Text(.columnScanner), value: \.scannerOrder) { row in
                Text(row.scannerTitle).foregroundStyle(.textSecondary)
            }
            .width(88)

            TableColumn(Text(.columnFinding), value: \.title) { row in
                VStack(alignment: .leading, spacing: Self.subtitleGap) {
                    Text(row.title)
                        .font(.headline)
                        .foregroundStyle(.textPrimary)

                    FindingSubtitle(finding: row.finding)
                }
                .lineLimit(1)
                .padding(.vertical, Spacing.tight)
            }
            .width(min: 150, ideal: 200)

            TableColumn(Text(.columnOrigin), value: \.origin) { row in
                Text(row.origin)
                    .foregroundStyle(.textSecondary)
                    .lineLimit(1)
            }
            .width(112)

            TableColumn(Text(.columnAmount), value: \.amount) { row in
                Text(row.amountText)
                    .monospacedDigit()
                    .foregroundStyle(row.isAssessed ? .textPrimary : .textSecondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .width(96)

            TableColumn(Text(.columnSafety), value: \.safetyOrder) { row in
                SafetyBadge(safety: row.finding.safety)
            }
            .width(104)
        }
        .alternatingRowBackgrounds(.disabled)
        .overlay {
            if !query.isEmpty, rows.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
        .contextMenu(forSelectionType: ReportRow.ID.self) { ids in
            if let row = row(ids) {
                Button(String(localized: .reportOpenScanner)) { onOpen(row.finding) }

                if !row.finding.paths.isEmpty {
                    Button(String(localized: .actionReveal)) { FileActions.reveal(row.finding.paths) }
                }
            }
        } primaryAction: { ids in
            if let row = row(ids) {
                onOpen(row.finding)
            }
        }
    }

    private func row(_ ids: Set<ReportRow.ID>) -> ReportRow? {
        ids.first.flatMap { id in rows.first { $0.id == id } }
    }
}
