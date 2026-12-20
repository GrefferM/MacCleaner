import Core
import SwiftUI

struct FindingName: View {
    let row: FindingTableRow

    private static let slot: CGFloat = 16
    private static let afterChevron: CGFloat = 6
    private static let afterMarker: CGFloat = 8
    private static let titleGap: CGFloat = 6
    private static let subtitleGap: CGFloat = 2
    private static let rowInset: CGFloat = 4

    var body: some View {
        HStack(spacing: 0) {
            Group {
                if row.isExpandable {
                    Image(systemName: "chevron.right")
                        .font(.detail.weight(.semibold))
                        .tone(.textTertiary)
                        .rotationEffect(.degrees(row.isExpanded ? 90 : 0))
                } else {
                    Color.clear
                }
            }
            .frame(width: Self.slot)
            .padding(.leading, CGFloat(row.depth) * TreeGuide.indent)
            .padding(.trailing, Self.afterChevron)

            switch row.content {
            case let .group(group):
                HStack(spacing: Self.afterMarker) {
                    if group.showsMarker {
                        GroupMarker(group: group)
                    }

                    HStack(spacing: Self.titleGap) {
                        Text(group.title)
                            .font(.headline)
                            .tone(.textPrimary)

                        Text(group.count, format: .number)
                            .tone(.textTertiary)
                    }
                }
            case let .finding(finding):
                VStack(alignment: .leading, spacing: Self.subtitleGap) {
                    HStack(spacing: Self.titleGap) {
                        Text(finding.title)
                            .font(.headline)
                            .tone(.textPrimary)

                        if let tag = finding.tag {
                            FindingTag(title: tag)
                        }
                    }

                    FindingSubtitle(finding: finding)
                }
            case let .context(finding, _):
                VStack(alignment: .leading, spacing: Self.subtitleGap) {
                    Text(finding.title)
                        .tone(.textSecondary)

                    FindingSubtitle(finding: finding)
                }
            }
        }
        .lineLimit(1)
        .padding(.vertical, Spacing.tight)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(alignment: .leading) {
            TreeGuide(
                depth: row.depth,
                isLast: row.isLast,
                continuing: row.continuing,
                isExpanded: row.isExpanded,
                isLeaf: !row.isExpandable,
                inset: Self.rowInset
            )
        }
    }
}
