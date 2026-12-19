import Core
import SwiftUI

struct TopFindingsView: View {
    let groups: [FindingGroup]
    let isLive: Bool
    let onOpen: (Screen) -> Void
    let onFocus: (Finding) -> Void

    @State private var expanded: Set<String>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        groups: [FindingGroup],
        isLive: Bool,
        onOpen: @escaping (Screen) -> Void,
        onFocus: @escaping (Finding) -> Void,
        expanded: Set<String> = []
    ) {
        self.groups = groups
        self.isLive = isLive
        self.onOpen = onOpen
        self.onFocus = onFocus
        _expanded = State(initialValue: expanded)
    }

    private static let headerHeight: CGFloat = 28

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(.overviewTopTitle)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.textPrimary)

                Spacer()

                if isLive {
                    Text(.overviewTopLive)
                        .font(.callout)
                        .foregroundStyle(.textTertiary)
                } else {
                    Button(String(localized: .actionReport)) { onOpen(.report) }
                        .buttonStyle(.plain)
                        .font(.callout)
                        .foregroundStyle(.textSecondary)
                }
            }
            .padding(.bottom, Spacing.small)

            FindingColumns {
                Text(.columnCategory)
            } scanner: {
                Text(.columnScanner)
            } size: {
                Text(.columnReclaimable).foregroundStyle(.textPrimary)
            } safety: {
                Text(.columnSafety)
            }
            .font(.detail.weight(.semibold))
            .foregroundStyle(.textTertiary)
            .frame(height: Self.headerHeight)

            Divider()

            if groups.isEmpty {
                Text(isLive ? LocalizedStringResource.stateNothingYet : .stateNothingFound)
                    .font(.callout)
                    .foregroundStyle(.textTertiary)
                    .padding(Spacing.medium)
            }

            ForEach(groups) { group in
                Button { toggle(group.id) } label: {
                    TopGroupRow(group: group, isExpanded: expanded.contains(group.id))
                }
                .buttonStyle(.plain)

                if expanded.contains(group.id) {
                    let findings = group.findings.byReclaimable

                    ForEach(findings) { finding in
                        Button { onFocus(finding) } label: {
                            TopFindingRow(finding: finding, isLast: finding.id == findings.last?.id)
                        }
                        .buttonStyle(.plain)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }
        }
    }

    private func toggle(_ id: String) {
        withAnimation(Motion.animation(Motion.standard, reduceMotion: reduceMotion)) {
            if expanded.contains(id) {
                expanded.remove(id)
            } else {
                expanded.insert(id)
            }
        }
    }
}

private enum RowMetrics {
    static let groupHeight: CGFloat = 34
    static let findingHeight: CGFloat = 44
    static let slot: CGFloat = 16
    static let afterChevron: CGFloat = 6
    static let afterMarker: CGFloat = 8
    static let titleGap: CGFloat = 6
}

private struct TopGroupRow: View {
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
                    .frame(width: RowMetrics.slot)
                    .padding(.trailing, RowMetrics.afterChevron)

                HStack(spacing: RowMetrics.afterMarker) {
                    GroupMarker(group: group)

                    HStack(spacing: RowMetrics.titleGap) {
                        Text(group.title)
                            .fontWeight(.semibold)
                            .foregroundStyle(.textPrimary)

                        Text(group.findings.count, format: .number)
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
        .frame(minHeight: RowMetrics.groupHeight)
        .background(alignment: .leading) {
            TreeGuide(depth: 0, isLast: false, continuing: [], isExpanded: isExpanded, isLeaf: false)
                .padding(.leading, Spacing.medium)
        }
        .contentShape(.rect)
        .accessibilityAddTraits(.isButton)
    }
}

private struct TopFindingRow: View {
    let finding: Finding
    let isLast: Bool

    var body: some View {
        FindingColumns {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: RowMetrics.titleGap) {
                    Text(finding.title)
                        .fontWeight(.semibold)
                        .foregroundStyle(.textPrimary)

                    if finding.flags.contains(.ownerMissing) {
                        FindingTag(title: .tagLeftover)
                    }
                }

                FindingSubtitle(finding: finding)
            }
            .lineLimit(1)
            .padding(.leading, TreeGuide.indent + RowMetrics.slot + RowMetrics.afterChevron)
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
        .frame(minHeight: RowMetrics.findingHeight)
        .background(alignment: .leading) {
            TreeGuide(depth: 1, isLast: isLast, continuing: [], isExpanded: false, isLeaf: true)
                .padding(.leading, Spacing.medium)
        }
        .contentShape(.rect)
    }
}

private struct ReclaimableText: View {
    let bytes: Int64?
    let help: String

    var body: some View {
        Text(bytes?.fileSize ?? String(localized: .valueNone))
            .monospacedDigit()
            .foregroundStyle(bytes == nil ? .textTertiary : .textPrimary)
            .help(help)
    }
}

private struct FindingColumns<Name: View, Scanner: View, Size: View, Safety: View>: View {
    @ViewBuilder let name: Name
    @ViewBuilder let scanner: Scanner
    @ViewBuilder let size: Size
    @ViewBuilder let safety: Safety

    private static var scannerWidth: CGFloat { 110 }
    private static var sizeWidth: CGFloat { 100 }
    private static var safetyWidth: CGFloat { 110 }

    var body: some View {
        HStack(spacing: Spacing.medium) {
            name.frame(maxWidth: .infinity, alignment: .leading)
            scanner.frame(width: Self.scannerWidth, alignment: .leading)
            size.frame(width: Self.sizeWidth, alignment: .trailing)
            safety.frame(width: Self.safetyWidth, alignment: .leading)
        }
        .padding(.horizontal, Spacing.medium)
    }
}
