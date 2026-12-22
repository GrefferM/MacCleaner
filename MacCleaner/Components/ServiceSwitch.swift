import Core
import SwiftUI

struct ServiceSwitch: View {
    let name: String
    let command: ServiceCommand
    let isDisabled: Bool
    let isBusy: Bool
    let onConfirm: () -> Void

    @State private var isConfirming = false

    var body: some View {
        HStack(spacing: Spacing.small) {
            Button(String(localized: isDisabled ? .serviceEnableAsk : .serviceDisableAsk)) {
                isConfirming = true
            }

            if isBusy {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .alert(
            Text(isDisabled ? .serviceEnableTitle(name: name) : .serviceDisableTitle(name: name)),
            isPresented: $isConfirming
        ) {
            Button(String(localized: isDisabled ? .serviceEnable : .serviceDisable), action: onConfirm)

            Button(String(localized: .actionCancel), role: .cancel) {}
        } message: {
            Text(
                isDisabled
                    ? .serviceEnableMessage(command: command.commandLine)
                    : .serviceDisableMessage(command: command.commandLine)
            )
        }
    }
}
