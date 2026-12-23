import SwiftUI

struct QuitButton: View {
    let name: String
    let memory: Int64
    let isBusy: Bool
    let onConfirm: () -> Void

    @State private var isConfirming = false

    var body: some View {
        HStack(spacing: Spacing.small) {
            Button(String(localized: .serviceQuitAsk)) { isConfirming = true }

            if isBusy {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .alert(Text(.serviceQuitTitle(name: name)), isPresented: $isConfirming) {
            Button(String(localized: .serviceQuit), action: onConfirm)

            Button(String(localized: .actionCancel), role: .cancel) {}
        } message: {
            Text(.serviceQuitMessage(memory: memory.memorySize))
        }
    }
}
