import SwiftUI

struct CleanupSectionView: View {
    let section: CleanupSection
    let isExpanded: Bool
    let onExpand: () -> Void
    let onToggle: (CleanupRow) -> Void

    private static let inset: CGFloat = 20
    private static let noteInset: CGFloat = 44

    var body: some View {
        Button(action: onExpand) {
            CleanupSectionHeader(section: section, isExpanded: isExpanded)
        }
        .buttonStyle(.plain)

        Divider()

        if isExpanded {
            if let note = section.note {
                Text(note)
                    .font(.callout)
                    .foregroundStyle(.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Spacing.small)
                    .padding(.leading, Self.noteInset)
                    .padding(.trailing, Self.inset)

                Divider()
            }

            ForEach(section.rows) { row in
                VStack(spacing: 0) {
                    CleanupRowView(row: row) { onToggle(row) }

                    Divider()
                }
            }
        }
    }
}
