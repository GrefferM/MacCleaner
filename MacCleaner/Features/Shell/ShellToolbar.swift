import Core
import SwiftUI

struct ShellToolbar: ToolbarContent {
    let scanTitle: String
    let canScan: Bool
    let isScanning: Bool
    let canToggleInspector: Bool
    @Binding var safetyFilter: Safety?
    @Binding var isInspectorPresented: Bool
    let onScan: () -> Void
    let onStop: () -> Void

    var body: some ToolbarContent {
        ToolbarItem {
            Menu {
                Picker("Рівень безпечності", selection: $safetyFilter) {
                    Text("Усі рівні").tag(Safety?.none)
                    Divider()
                    ForEach(Safety.allCases, id: \.self) { safety in
                        Label(safety.title, systemImage: safety.symbol)
                            .tag(Optional(safety))
                    }
                }
                .pickerStyle(.inline)
            } label: {
                Label(safetyFilter?.title ?? "Усі рівні", systemImage: "line.3.horizontal.decrease")
                    .labelStyle(.titleAndIcon)
            }
        }
        ToolbarItem(placement: .primaryAction) {
            if isScanning {
                Button("Зупинити", systemImage: "stop", action: onStop)
                    .labelStyle(.titleAndIcon)
                    .keyboardShortcut(".", modifiers: .command)
            } else {
                Button(scanTitle, systemImage: "arrow.clockwise", action: onScan)
                    .labelStyle(.titleAndIcon)
                    .buttonStyle(.borderedProminent)
                    .disabled(!canScan)
            }
        }
        if canToggleInspector {
            ToolbarItem(placement: .primaryAction) {
                Button("Інспектор", systemImage: "sidebar.right") {
                    isInspectorPresented.toggle()
                }
                .keyboardShortcut("i", modifiers: [.command, .option])
            }
        }
    }
}
