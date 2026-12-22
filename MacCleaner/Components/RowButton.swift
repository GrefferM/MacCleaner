import SwiftUI

struct RowButton: View {
    let title: LocalizedStringResource
    let action: () -> Void

    @Environment(\.backgroundProminence) private var prominence

    var body: some View {
        Button(String(localized: title), action: action)
            .buttonStyle(.borderless)
            .controlSize(.small)
            .tint(prominence == .increased ? .white : .accentColor)
    }
}

#Preview("Light") {
    RowButton(title: .historyRestore, action: {})
        .padding(Spacing.large)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    RowButton(title: .historyRestore, action: {})
        .padding(Spacing.large)
        .preferredColorScheme(.dark)
}
