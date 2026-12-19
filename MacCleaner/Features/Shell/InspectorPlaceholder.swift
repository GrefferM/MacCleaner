import SwiftUI

struct InspectorPlaceholder: View {
    var body: some View {
        ContentUnavailableView(
            String(localized: .inspectorEmptyTitle),
            systemImage: "sidebar.right",
            description: Text(.inspectorEmptyMessage)
        )
        .foregroundStyle(.textTertiary)
    }
}
