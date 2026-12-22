import Core
import SwiftUI

struct MarkSection: View {
    let finding: Finding

    @Environment(\.findingMarks) private var marks

    private var title: LocalizedStringResource {
        guard finding.command == nil else { return .cleanupRemove }

        return finding.attachments.isEmpty ? .cleanupMove : .cleanupMoveApp
    }

    var body: some View {
        InspectorSection(title: String(localized: .cleanupTitle)) {
            if let obstacle = finding.markObstacle {
                Text(obstacle)
                    .foregroundStyle(.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                let running = marks.runningApps(finding)

                VStack(alignment: .leading, spacing: Spacing.small) {
                    HStack(spacing: Spacing.small) {
                        MarkBox(
                            title: String(localized: title),
                            isOn: marks.marked.contains(finding.id)
                        ) {
                            marks.toggle(finding)
                        }

                        Text(title)
                            .foregroundStyle(.textPrimary)
                            .onTapGesture { marks.toggle(finding) }
                            .accessibilityHidden(true)
                    }

                    if let command = finding.command {
                        PathText(path: command.commandLine)

                        Text(.cleanupPermanentInspector)
                            .foregroundStyle(.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if !running.isEmpty {
                        RunningBanner(names: running, detail: .cleanupRunningInspector)
                    }
                }
            }
        }
    }
}
