import Core
import SwiftUI

struct ReportView: View {
    @Environment(ScanStore.self) private var store
    @Environment(\.searchQuery) private var search
    let filter: Safety?
    let onScan: () -> Void
    let onOpen: (Finding) -> Void

    @State private var scope: ScannerID?
    @State private var sortOrder = [KeyPathComparator(\ReportRow.amount, order: .reverse)]

    private var allRows: [ReportRow] {
        store.findings.leaves.map(ReportRow.init).filter { filter == nil || $0.finding.safety == filter }
    }

    private var rows: [ReportRow] {
        allRows
            .filter { (scope == nil || $0.finding.scanner == scope) && $0.matches(search) }
            .sorted(using: sortOrder)
    }

    var body: some View {
        if store.hasScanned {
            content
        } else {
            EmptyState(
                symbol: Screen.report.symbol,
                title: .stateNotScanned,
                message: Text(Screen.report.summary),
                actionTitle: Screen.report.scanTitle,
                action: onScan
            )
            .disabled(!store.canScan(Screen.report.scannerIDs))
        }
    }

    private var content: some View {
        let rows = rows

        return VStack(alignment: .leading, spacing: Spacing.large) {
            HStack(alignment: .top) {
                ReportMetrics(rows: rows)

                Spacer()

                ReportExportMenu(rows: rows)
            }

            ReportScopePicker(rows: allRows, scope: $scope)

            ReportTable(rows: rows, sortOrder: $sortOrder, onOpen: onOpen)
        }
    }
}
