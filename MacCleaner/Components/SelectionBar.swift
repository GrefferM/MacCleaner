import SwiftUI

struct SelectionBar: View {
    let count: Int
    let size: Int64
    let parts: String
    let title: LocalizedStringResource
    let isEnabled: Bool
    let onClear: () -> Void
    let onMove: () -> Void

    private static let gap: CGFloat = 14
    private static let lineGap: CGFloat = 1
    private static let leadingInset: CGFloat = 18
    private static let trailingInset: CGFloat = 6
    private static let height: CGFloat = 46

    var body: some View {
        HStack(spacing: Self.gap) {
            VStack(alignment: .leading, spacing: Self.lineGap) {
                Text(.cleanupMarked(count: count, size: size.fileSize))
                    .fontWeight(.semibold)
                    .foregroundStyle(.textPrimary)

                Text(verbatim: parts)
                    .font(.detail)
                    .foregroundStyle(.textTertiary)
            }
            .monospacedDigit()

            Button(String(localized: .cleanupClear), action: onClear)
                .buttonStyle(.borderless)
                .tint(.accentColor)

            Button(action: onMove) {
                Label(String(localized: title), systemImage: "trash")
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .disabled(!isEnabled)
        }
        .padding(.leading, Self.leadingInset)
        .padding(.trailing, Self.trailingInset)
        .frame(height: Self.height)
        .glassEffect(.regular, in: .capsule)
        .fixedSize()
        .accessibilityElement(children: .contain)
    }
}
