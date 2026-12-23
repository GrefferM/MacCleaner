import Core
import SwiftUI

struct ServiceSection: View {
    let finding: Finding
    let control: ServiceControl

    @Environment(\.serviceActions) private var actions

    private var isDisabled: Bool { finding.state == .disabled }

    var body: some View {
        InspectorSection(title: String(localized: .serviceTitle)) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                switch control {
                case let .agent(service):
                    note(isDisabled ? .serviceAgentDisabled : .serviceAgentNote)

                    ServiceSwitch(
                        name: finding.title,
                        command: isDisabled ? .enable(service) : .disable(service),
                        isDisabled: isDisabled,
                        isBusy: actions.busy == finding.id,
                        onConfirm: { actions.toggle(finding) }
                    )
                    .disabled(actions.busy != nil)

                    if let failure = actions.failures[finding.id] {
                        SettingAlert(text: failure)
                    }
                case let .daemon(service):
                    let command = isDisabled ? ServiceCommand.enable(service) : .disable(service)

                    note(isDisabled ? .serviceDaemonDisabled : .serviceDaemonNote)

                    PathText(path: command.commandLine)

                    Button { actions.copy(command.commandLine) } label: {
                        Label(String(localized: .actionCopy), systemImage: "doc.on.doc")
                    }
                    .controlSize(.small)
                case .loginItem:
                    note(.serviceLoginNote)

                    Button(String(localized: .actionOpenLoginItems), action: actions.openLoginItems)
                        .controlSize(.small)
                case .app:
                    note(.serviceAppNote)

                    QuitButton(
                        name: finding.title,
                        memory: finding.load?.memoryBytes ?? 0,
                        isBusy: actions.busy == finding.id,
                        onConfirm: { actions.toggle(finding) }
                    )
                    .disabled(actions.busy != nil)

                    if let failure = actions.failures[finding.id] {
                        SettingAlert(text: failure)
                    }
                }
            }
        }
    }

    private func note(_ text: LocalizedStringResource) -> some View {
        Text(text)
            .foregroundStyle(.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
