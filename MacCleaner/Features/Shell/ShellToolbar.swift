import Core
import SwiftUI

struct ShellToolbar: ToolbarContent {
    let scanTitle: LocalizedStringResource
    let scanChoices: [Screen]
    let canScan: Bool
    let filter: Binding<Safety?>?
    let isScanning: Bool
    let hasInspector: Bool
    @Binding var isInspectorPresented: Bool
    let canScanScreen: (Screen) -> Bool
    let onScan: () -> Void
    let onScanScreen: (Screen) -> Void
    let onStop: () -> Void

    private static let scanSymbol = "arrow.clockwise"

    var body: some ToolbarContent {
        if let filter {
            ToolbarItem {
                SafetyFilterMenu(selection: filter)
            }
        }

        ToolbarItem {
            if isScanning {
                Button(action: onStop) {
                    ToolbarLabel(title: .actionStop, symbol: "stop")
                        .labelStyle(.titleAndIcon)
                }
                .keyboardShortcut(".", modifiers: .command)
                .fixedSize()
            } else if scanChoices.isEmpty {
                Button(action: onScan) {
                    ToolbarLabel(title: scanTitle, symbol: Self.scanSymbol)
                        .labelStyle(.titleAndIcon)
                }
                .buttonStyle(.borderedProminent)
                .fixedSize()
                .disabled(!canScan)
            } else {
                Menu {
                    ForEach(scanChoices, id: \.self) { screen in
                        Button { onScanScreen(screen) } label: {
                            ToolbarLabel(title: screen.title, symbol: screen.symbol)
                        }
                        .disabled(!canScanScreen(screen))
                    }
                } label: {
                    ToolbarLabel(title: scanTitle, symbol: Self.scanSymbol)
                        .labelStyle(.titleAndIcon)
                } primaryAction: {
                    onScan()
                }
                .buttonStyle(.borderedProminent)
                .fixedSize()
                .disabled(!canScan)
            }
        }

        ToolbarSpacer(.fixed)

        ToolbarItem {
            InspectorToggle(isPresented: $isInspectorPresented)
                .disabled(!hasInspector)
        }
    }
}

private struct ToolbarLabel: View {
    let title: LocalizedStringResource
    let symbol: String

    var body: some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: symbol)
        }
    }
}
