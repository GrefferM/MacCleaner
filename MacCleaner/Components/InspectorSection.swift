import Core
import SwiftUI

struct InspectorSection<Content: View>: View {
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
