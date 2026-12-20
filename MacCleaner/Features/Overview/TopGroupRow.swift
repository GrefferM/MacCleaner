import Core
import SwiftUI

struct TopGroupRow: View {
    let group: FindingGroup
    let isExpanded: Bool

    private var scanner: ScannerID? { group.findings.first?.scanner }

    var body: some View {
        FindingColumns {
            HStack(spacing: 0) {
                Image(systemName: "chevron.right")
                    .font(.detail.weight(.semibold))
                    .foregroundStyle(.textTertiary)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    .frame(width: TopRowMetrics.slot)
                    .padding(.trailing, TopRowMetrics.afterChevron)

                HStack(spacing: TopRowMetrics.afterMarker) {
                    GroupMarker(group: group)

                    HStack(spacing: TopRowMetrics.titleGap) {
                        Text(group.title)
                            .fontWeight(.semibold)
                            .foregroundStyle(.textPrimary)

                        Text(group.count, format: .number)
                            .foregroundStyle(.textTertiary)
                    }
                }
            }
            .lineLimit(1)
        } scanner: {
            if let scanner {
                Text(Screen(scanner).title)
                    .font(.callout)
                    .foregroundStyle(.textSecondary)
            }
        } size: {
            ReclaimableText(bytes: group.reclaimable, help: "")
        } safety: {
            Color.clear.frame(height: 0)
        }
        .frame(minHeight: TopRowMetrics.groupHeight)
        .background(alignment: .leading) {
            TreeGuide(depth: 0, isLast: false, continuing: [], isExpanded: isExpanded, isLeaf: false)
                .padding(.leading, Spacing.medium)
        }
        .contentShape(.rect)
        .accessibilityAddTraits(.isButton)
    }
}
