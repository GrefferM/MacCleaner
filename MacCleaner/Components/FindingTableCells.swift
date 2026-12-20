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

struct GroupMarker: View {
    let group: FindingGroup

    private static let size: CGFloat = 8
    private static let radius: CGFloat = 2

    var body: some View {
        if let symbol = group.symbol {
            Image(systemName: symbol)
                .font(.detail)
                .tone(group.color)
                .frame(width: Self.size)
        } else {
            RoundedRectangle(cornerRadius: Self.radius)
                .fill(group.color)
                .frame(width: Self.size, height: Self.size)
        }
    }
}

struct FindingSubtitle: View {
    let finding: Finding

    var body: some View {
        if let subtitle = finding.subtitle {
            Text(subtitle)
                .font(.detail)
                .tone(.textTertiary)
                .truncationMode(.tail)
        } else if let path = finding.paths.first?.displayPath {
            Text(path)
                .font(.path)
                .tone(.textTertiary)
                .truncationMode(.middle)
        }
    }
}

struct SafetyCell: View {
    let row: FindingTableRow

    var body: some View {
        Group {
            if case let .finding(finding) = row.content {
                SafetyBadge(safety: finding.safety)
                    .help(finding.safetyReason)
            } else {
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SizeText: View {
    let bytes: Int64?
    var isBlank = false
    var isMuted = false

    var body: some View {
        Text(isBlank ? "" : bytes?.fileSize ?? String(localized: .valueNone))
            .monospacedDigit()
            .tone(isMuted ? .textTertiary : .textPrimary)
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

extension View {
    func rowToggle(_ row: FindingTableRow, action: @escaping (FindingTableRow) -> Void) -> some View {
        frame(maxHeight: .infinity)
            .contentShape(.rect)
            .onTapGesture {
                guard row.isToggleable else { return }

                action(row)
            }
            .accessibilityAddTraits(row.isToggleable ? .isButton : [])
    }
}

struct DetailText: View {
    let text: String?

    private static let font = Font.system(size: 12)

    var body: some View {
        Text(text ?? "")
            .font(Self.font)
            .tone(.textSecondary)
            .truncationMode(.tail)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StateText: View {
    let finding: Finding?

    private static let font = Font.system(size: 12)
    private static let visibleLoad = 0.1

    private var text: String {
        guard let state = finding?.state else { return "" }

        if let cpu = finding?.load?.cpuPercent, state.isRunning, cpu >= Self.visibleLoad {
            return String(localized: .stateCpu(percent: (cpu / 100).formatted(.percent.precision(.fractionLength(1)))))
        }

        return String(localized: state.title)
    }

    var body: some View {
        Text(text)
            .font(Self.font)
            .tone(finding?.state?.isRunning == true ? .textPrimary : .textSecondary)
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}
