import SwiftUI

struct TrashBanner: View {
    let size: Int64
    let onOpenTrash: () -> Void
    let onHistory: () -> Void

    var body: some View {
        HStack(spacing: Spacing.medium) {
            Image(systemName: "trash")
                .foregroundStyle(.tint)

            Text(.cleanupBanner(size: size.fileSize))
                .foregroundStyle(.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(String(localized: .actionOpenTrash), action: onOpenTrash)
            Button(String(localized: .screenHistoryTitle), action: onHistory)
        }
        .buttonStyle(.borderless)
        .tint(.accentColor)
        .font(.callout)
        .padding(Spacing.medium)
        .background(.bgSunken, in: .rect(cornerRadius: Radius.large))
    }
}
