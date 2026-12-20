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
