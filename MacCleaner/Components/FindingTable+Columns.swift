import Core
import SwiftUI

extension FindingTable {
    @ViewBuilder var table: some View {
        switch columns {
        case .disk: diskTable
        case .background: backgroundTable
        case .installed: installedTable
        case .leftovers: leftoversTable
        case .memory: memoryTable
        }
    }

    private var markColumn: some TableColumnContent<FindingTableRow, Never> {
        TableColumn(Text(verbatim: "")) { row in
            MarkCell(row: row)
        }
        .width(16)
    }

    private var sizeColumn: some TableColumnContent<FindingTableRow, Never> {
        TableColumn(String(localized: .columnSize)) { row in
            SizeText(bytes: row.size, isBlank: row.isSizeBlank)
                .rowToggle(row, action: toggle)
        }
        .width(84)
    }

    private var safetyColumn: some TableColumnContent<FindingTableRow, Never> {
        TableColumn(String(localized: .columnSafety)) { row in
            SafetyCell(row: row)
                .rowToggle(row, action: toggle)
        }
        .width(104)
    }

    private func nameColumn(
        _ title: LocalizedStringResource,
        min: CGFloat,
        ideal: CGFloat
    ) -> some TableColumnContent<FindingTableRow, Never> {
        TableColumn(String(localized: title)) { row in
            FindingName(row: row)
                .rowToggle(row, action: toggle)
        }
        .width(min: min, ideal: ideal)
    }

    private var backgroundTable: some View {
        Table(rows, selection: $selection) {
            markColumn

            nameColumn(.columnLabel, min: 160, ideal: 220)

            if !isNarrow {
                TableColumn(String(localized: .columnSigner)) { row in
                    DetailText(text: row.finding?.signer?.replacing(#/\s\([A-Z0-9]{10}\)$/#, with: ""))
                        .rowToggle(row, action: toggle)
                }
                .width(100)
            }

            TableColumn(String(localized: .columnState)) { row in
                StateText(finding: row.finding)
                    .rowToggle(row, action: toggle)
            }
            .width(84)

            safetyColumn
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private var installedTable: some View {
        Table(rows, selection: $selection) {
            markColumn

            nameColumn(.columnName, min: 150, ideal: 208)

            if !isNarrow {
                TableColumn(String(localized: .columnSource)) { row in
                    Group {
                        if let source = row.finding?.source {
                            SourceChip(source: source)
                        } else {
                            Color.clear
                        }
                    }
                    .rowToggle(row, action: toggle)
                }
                .width(118)
            }

            sizeColumn

            safetyColumn
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private var leftoversTable: some View {
        Table(rows, selection: $selection) {
            markColumn

            nameColumn(.columnName, min: 150, ideal: 208)

            if !isNarrow {
                TableColumn(String(localized: .columnApp)) { row in
                    DetailText(text: row.finding?.status)
                        .rowToggle(row, action: toggle)
                }
                .width(104)
            }

            sizeColumn

            safetyColumn
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private var memoryTable: some View {
        Table(rows, selection: $selection) {
            nameColumn(.columnName, min: 160, ideal: 240)

            if !isNarrow {
                TableColumn(String(localized: .columnProcesses)) { row in
                    DetailText(text: row.finding?.status)
                        .rowToggle(row, action: toggle)
                }
                .width(84)
            }

            TableColumn(String(localized: .columnMemory)) { row in
                Text(row.memory.memorySize)
                    .monospacedDigit()
                    .tone(.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .rowToggle(row, action: toggle)
            }
            .width(96)

            safetyColumn
        }
        .alternatingRowBackgrounds(.disabled)
    }

    private var diskTable: some View {
        Table(rows, selection: $selection) {
            markColumn

            nameColumn(.columnName, min: 160, ideal: 220)

            if !isNarrow {
                sizeColumn
            }

            TableColumn(String(localized: .columnReclaimable)) { row in
                SizeText(bytes: row.reclaimable, isMuted: row.isContext)
                    .help(row.reclaimableHelp)
                    .rowToggle(row, action: toggle)
            }
            .width(112)

            safetyColumn
        }
        .alternatingRowBackgrounds(.disabled)
    }
}
