import Core
import SwiftUI

struct ReportScopePicker: View {
    let rows: [ReportRow]
    @Binding var scope: ScannerID?

    var body: some View {
        ViewThatFits(in: .horizontal) {
            picker.fixedSize()
            picker
        }
    }

    private var picker: some View {
        Picker(selection: $scope) {
            Text(.reportScopeAll(count: rows.count)).tag(ScannerID?.none)

            ForEach(ScannerID.allCases.filter(isPresent), id: \.self) { id in
                Text(.reportScopeScanner(scanner: String(localized: Screen(id).title), count: count(id)))
                    .tag(ScannerID?.some(id))
            }
        } label: {
            EmptyView()
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    private func isPresent(_ id: ScannerID) -> Bool {
        count(id) > 0
    }

    private func count(_ id: ScannerID) -> Int {
        rows.count { $0.finding.scanner == id }
    }
}
