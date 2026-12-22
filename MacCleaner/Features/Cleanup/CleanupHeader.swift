import SwiftUI

struct CleanupHeader: View {
    let session: CleanupSession

    private static let titleFont = Font.system(size: 15, weight: .semibold)
    private static let gap: CGFloat = 2

    private var title: LocalizedStringResource {
        let done = session.trashedEntries.count
        let total = session.chosen.count

        return switch session.phase {
        case .planning: .cleanupPlanning
        case .confirming: .cleanupConfirmTitle(count: total)
        case .running: .cleanupRunning
        case .finished where session.isRestored: .cleanupRestoredTitle(done: session.restoredCount, total: total)
        case .finished where session.wasStopped: .cleanupStoppedTitle(done: done, total: total)
        case .finished: .cleanupResultTitle(done: done, total: total)
        }
    }

    private var detail: LocalizedStringResource? {
        switch session.phase {
        case .planning: nil
        case .confirming: .cleanupConfirmDetail(size: session.chosenSize.fileSize)
        case .running: .cleanupRunningDetail
        case .finished where session.isRestored: .cleanupRestoredDetail
        case .finished where session.trashedEntries.isEmpty: nil
        case .finished: .cleanupResultDetail(size: session.trashedSize.fileSize)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Self.gap) {
                Text(title)
                    .font(Self.titleFont)
                    .foregroundStyle(.textPrimary)

                if let detail {
                    Text(detail)
                        .font(.callout)
                        .foregroundStyle(.textSecondary)
                }
            }

            if session.phase == .confirming, !session.runningNames.isEmpty {
                RunningBanner(names: session.runningNames, detail: .cleanupRunningBanner)
            }

            if let failure = session.failure {
                SettingAlert(text: failure)
            }

            if session.phase == .running, session.showsProgress {
                CleanupProgress(done: session.finishedCount, total: session.chosen.count, size: session.trashedSize)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
