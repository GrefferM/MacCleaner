import Core
import SwiftUI

struct TopFindingRow: View {
    let finding: Finding
    let isLast: Bool

    var body: some View {
        FindingColumns {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: TopRowMetrics.titleGap) {
                    Text(finding.title)
                        .fontWeight(.semibold)
                        .foregroundStyle(.textPrimary)

                    if let tag = finding.tag {
                        FindingTag(title: tag)
                    }
                }

                FindingSubtitle(finding: finding)
            }
            .lineLimit(1)
            .padding(.leading, TreeGuide.indent + TopRowMetrics.slot + TopRowMetrics.afterChevron)
        } scanner: {
            Text(Screen(finding.scanner).title)
                .font(.callout)
                .foregroundStyle(.textSecondary)
        } size: {
            ReclaimableText(bytes: finding.reclaimable, help: finding.reclaimable == nil ? finding.summary : "")
        } safety: {
            SafetyBadge(safety: finding.safety)
                .help(finding.safetyReason)
        }
        .frame(minHeight: TopRowMetrics.findingHeight)
        .background(alignment: .leading) {
            TreeGuide(depth: 1, isLast: isLast, continuing: [], isExpanded: false, isLeaf: true)
                .padding(.leading, Spacing.medium)
        }
        .contentShape(.rect)
    }
}
