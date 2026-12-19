import Core
import SwiftUI

struct TopFindingsView: View {
    let findings: [Finding]
    let isLive: Bool
    let onOpen: (Screen) -> Void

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
                Text(.columnFinding)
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

            if findings.isEmpty {
                Text(isLive ? LocalizedStringResource.stateNothingYet : .stateNothingFound)
                    .font(.callout)
                    .foregroundStyle(.textTertiary)
                    .padding(Spacing.medium)
            }

            ForEach(findings) { finding in
                Button { onOpen(Screen(finding.scanner)) } label: {
                    TopFindingRow(finding: finding)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct TopFindingRow: View {
    let finding: Finding

    private static let minHeight: CGFloat = 44
    private static let markerSize: CGFloat = 7
    private static let markerRadius: CGFloat = 2
    private static let nameGap: CGFloat = 10

    private var path: String? { finding.paths.first?.displayPath }

    var body: some View {
        FindingColumns {
            HStack(spacing: Self.nameGap) {
                RoundedRectangle(cornerRadius: Self.markerRadius)
                    .fill(finding.category?.color ?? .textTertiary)
                    .frame(width: Self.markerSize, height: Self.markerSize)

                VStack(alignment: .leading, spacing: 0) {
                    Text(finding.title)
                        .fontWeight(.semibold)
                        .foregroundStyle(.textPrimary)

                    if let detail = path ?? finding.subtitle {
                        Text(detail)
                            .font(path == nil ? .detail : .path)
                            .foregroundStyle(.textTertiary)
                            .truncationMode(.middle)
                    }
                }
                .lineLimit(1)
            }
        } scanner: {
            Text(Screen(finding.scanner).title)
                .font(.callout)
                .foregroundStyle(.textSecondary)
        } size: {
            Text(finding.reclaimable?.fileSize ?? String(localized: .valueNone))
                .monospacedDigit()
                .foregroundStyle(finding.reclaimable == nil ? .textTertiary : .textPrimary)
                .help(finding.reclaimable == nil ? finding.summary : "")
        } safety: {
            SafetyBadge(safety: finding.safety)
                .help(finding.safetyReason)
        }
        .frame(minHeight: Self.minHeight)
        .contentShape(.rect)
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
