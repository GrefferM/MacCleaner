import Core
import SwiftUI

struct PathBox: View {
    let path: String
    let onReveal: () -> Void
    let onCopy: () -> Void

    private static let gap: CGFloat = 6

    var body: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            PathText(path: path)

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
