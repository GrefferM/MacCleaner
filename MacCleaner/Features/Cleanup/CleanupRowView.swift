import SwiftUI

struct CleanupRowView: View {
    let row: CleanupRow
    let onToggle: () -> Void

    private static let gap: CGFloat = 12
    private static let lineGap: CGFloat = 1
    private static let inset: CGFloat = 20
    private static let height: CGFloat = 40
    private static let reasonWidth: CGFloat = 220
    private static let sizeWidth: CGFloat = 76

    private var isMuted: Bool { row.status == .refused || row.status == .choice(isOn: false) }

    var body: some View {
        HStack(spacing: Self.gap) {
            CleanupStatusIcon(row: row, onToggle: onToggle)

            VStack(alignment: .leading, spacing: Self.lineGap) {
                HStack(spacing: Spacing.tight) {
                    Text(verbatim: row.title)
                        .fontWeight(.semibold)
                        .foregroundStyle(isMuted ? .textSecondary : .textPrimary)

                    if let tag = row.tag {
                        FindingTag(title: tag)
                    }
                }

                Text(verbatim: row.path)
                    .font(.path)
                    .foregroundStyle(.textTertiary)
                    .truncationMode(row.isCommand ? .tail : .middle)
                    .help(Text(verbatim: row.path))
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(verbatim: row.reason)
                .font(.callout)
                .foregroundStyle(row.status == .failed ? .safetyRisky : .textSecondary)
                .lineLimit(row.status == .failed ? nil : 2)
                .help(Text(verbatim: row.reason))
                .frame(width: Self.reasonWidth, alignment: .leading)

            Text(verbatim: row.size?.fileSize ?? "")
                .monospacedDigit()
                .foregroundStyle(isMuted ? .textSecondary : .textPrimary)
                .frame(width: Self.sizeWidth, alignment: .trailing)
        }
        .padding(.vertical, Spacing.tight)
        .padding(.horizontal, Self.inset)
        .frame(minHeight: Self.height)
    }
}
