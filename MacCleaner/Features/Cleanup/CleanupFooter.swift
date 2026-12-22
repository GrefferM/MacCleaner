import SwiftUI

struct CleanupFooter: View {
    let session: CleanupSession
    let onClose: () -> Void
    let onRestoreAll: () -> Void

    private var confirmTitle: LocalizedStringResource {
        switch session.scope {
        case .trash: .cleanupMove
        case .permanent: .cleanupRemove
        case .mixed: .cleanupClean
        }
    }

    private var confirmNote: LocalizedStringResource {
        switch session.scope {
        case .trash: .cleanupConfirmNote
        case .permanent: .cleanupConfirmNotePermanent
        case .mixed: .cleanupConfirmNoteMixed
        }
    }

    var body: some View {
        HStack(spacing: Spacing.small) {
            switch session.phase {
            case .planning, .confirming:
                note(confirmNote, symbol: session.scope == .permanent ? "info.circle" : "clock.arrow.circlepath")

                Spacer()

                Button(String(localized: .actionCancel), action: onClose)
                    .keyboardShortcut(.cancelAction)

                Button(String(localized: confirmTitle), action: session.start)
                    .keyboardShortcut(session.hasRisky || session.scope != .trash ? nil : .defaultAction)
                    .disabled(session.phase == .planning || session.chosen.isEmpty)
            case .running:
                note(.cleanupStopNote, symbol: "info.circle")

                Spacer()

                Button(String(localized: .actionStop), action: session.stop)
                    .disabled(session.isStopping)
            case .finished:
                if session.scope != .permanent {
                    Button(String(localized: .historyRestoreAll), action: onRestoreAll)
                        .disabled(session.trashedEntries.isEmpty)
                }

                Spacer()

                if session.scope != .permanent {
                    Button(String(localized: .actionOpenTrash), action: FileActions.openTrash)
                }

                Button(String(localized: .actionDone), action: onClose)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .controlSize(.large)
    }

    private func note(_ text: LocalizedStringResource, symbol: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: symbol)
        }
        .font(.callout)
        .foregroundStyle(.textSecondary)
    }
}
