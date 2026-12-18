import SwiftUI

struct InspectorPlaceholder: View {
    var body: some View {
        ContentUnavailableView(
            "Нічого не вибрано",
            systemImage: "sidebar.right",
            description: Text("Деталі знахідки з'являться тут після вибору рядка.")
        )
        .foregroundStyle(.textTertiary)
    }
}
