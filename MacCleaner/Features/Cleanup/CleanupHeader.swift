import SwiftUI

struct CleanupHeader: View {
    let session: CleanupSession

    private static let titleFont = Font.system(size: 15, weight: .semibold)
    private static let gap: CGFloat = 2

    private var permanentDetail: LocalizedStringResource {
        if session.hasOnlyPackages {
            .cleanupPermanentDetailPackages
        } else if session.hasEstimate {
            .cleanupPermanentDetail
        } else {
            .cleanupPermanentDetailExact
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Self.gap) {
                Text(session.title)
                    .font(Self.titleFont)
                    .foregroundStyle(.textPrimary)

                if let detail = session.detail {
                    Text(detail)
                        .font(.callout)
                        .foregroundStyle(.textSecondary)
                }
            }

            if session.phase == .confirming {
                if session.scope != .trash {
                    NoticeBanner(
                        title: session.scope == .permanent ? .cleanupPermanentTitleAll : .cleanupPermanentTitle,
                        detail: permanentDetail,
                        tint: .safetyRisky,
                        fill: .safetyRiskyFill
                    )
                }

                if !session.runningNames.isEmpty {
                    RunningBanner(names: session.runningNames, detail: .cleanupRunningBanner)
                }
            }

            if let failure = session.failure {
                SettingAlert(text: failure)
            }

            if session.phase == .running, session.showsProgress {
                CleanupProgress(
                    done: session.finishedCount,
                    total: session.chosen.count,
                    size: session.scope == .trash
                        ? .cleanupProgressSize(size: session.trashedSize.fileSize)
                        : .cleanupProgressSizeMixed(size: (session.trashedSize + session.removedSize).fileSize)
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
