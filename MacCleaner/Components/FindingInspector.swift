import Core
import SwiftUI

struct FindingInspector: View {
    let finding: Finding
    let symbol: String
    let onReveal: () -> Void
    let onCopy: () -> Void

    private static let titleFont = Font.system(size: 15, weight: .semibold)
    private static let topGap: CGFloat = 10
    private static let titleGap: CGFloat = 6

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.regular) {
                HStack(alignment: .top, spacing: Self.topGap) {
                    OwnerIcon(owner: finding.owner, fallback: symbol)

                    VStack(alignment: .leading, spacing: Self.titleGap) {
                        Text(finding.title)
                            .font(Self.titleFont)
                            .foregroundStyle(.textPrimary)
                            .lineLimit(2)

                        HStack(spacing: Self.titleGap) {
                            SafetyBadge(safety: finding.safety)

                            if finding.flags.contains(.ownerMissing) {
                                FindingTag(title: .tagLeftover)
                            }
                        }
                    }
                }

                InspectorSection(title: String(localized: .inspectorWhat)) {
                    Text(finding.summary)
                        .foregroundStyle(.textPrimary)
                }

                ForEach(finding.facts, id: \.title) { section in
                    InspectorSection(title: section.title) {
                        FactList(facts: section.facts)
                    }
                }

                if let path = finding.paths.first?.displayPath {
                    InspectorSection(title: String(localized: .inspectorPath)) {
                        PathBox(path: path, onReveal: onReveal, onCopy: onCopy)
                    }
                }
            }
            .font(.callout)
            .padding(Spacing.regular)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct InspectorSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    private var gap: CGFloat { 4 }

    var body: some View {
        VStack(alignment: .leading, spacing: gap) {
            Text(title)
                .font(.detail.weight(.semibold))
                .foregroundStyle(.textTertiary)

            content
        }
    }
}

private struct FactList: View {
    let facts: [Fact]

    private static let rowGap: CGFloat = 3
    private static let wideGap: CGFloat = 2

    var body: some View {
        VStack(alignment: .leading, spacing: Self.rowGap) {
            ForEach(facts, id: \.label) { fact in
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.medium) {
                        Text(fact.label)
                            .foregroundStyle(.textSecondary)

                        Spacer(minLength: 0)

                        Text(fact.value)
                            .foregroundStyle(.textPrimary)
                            .monospacedDigit()
                    }

                    VStack(alignment: .leading, spacing: Self.wideGap) {
                        Text(fact.label)
                            .foregroundStyle(.textSecondary)

                        Text(fact.value)
                            .foregroundStyle(.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

private struct PathBox: View {
    let path: String
    let onReveal: () -> Void
    let onCopy: () -> Void

    private static let gap: CGFloat = 6

    var body: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            Text(path)
                .font(.path)
                .foregroundStyle(.textSecondary)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.small)
                .background(.bgSunken, in: .rect(cornerRadius: Radius.medium))

            HStack(spacing: Spacing.small) {
                Button(action: onReveal) {
                    Label(String(localized: .actionReveal), systemImage: "folder")
                }

                Button(action: onCopy) {
                    Label(String(localized: .actionCopy), systemImage: "doc.on.doc")
                }
            }
            .controlSize(.small)
        }
    }
}
