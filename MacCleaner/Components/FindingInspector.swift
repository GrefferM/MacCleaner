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

                            if let tag = finding.tag {
                                FindingTag(title: tag)
                            }
                        }
                    }
                }

                InspectorSection(title: String(localized: .inspectorWhat)) {
                    Text(finding.summary)
                        .foregroundStyle(.textPrimary)
                }

                if !finding.evidence.isEmpty {
                    InspectorSection(title: String(localized: .inspectorEvidence)) {
                        EvidenceList(reasons: finding.evidence)
                    }
                }

                ForEach(finding.facts, id: \.title) { section in
                    InspectorSection(title: section.title) {
                        FactList(facts: section.facts)
                    }
                }

                if let control = finding.service {
                    ServiceSection(finding: finding, control: control)
                }

                if finding.service == nil || finding.markObstacle == nil {
                    MarkSection(finding: finding)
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
