import SwiftUI

struct CleanupStatusIcon: View {
    let row: CleanupRow
    let onToggle: () -> Void

    private static let size: CGFloat = 16
    private static let waitingSize: CGFloat = 10
    private static let skipSize = CGSize(width: 8, height: 1.5)

    var body: some View {
        content
            .frame(width: Self.size, height: Self.size)
            .transition(.opacity)
    }

    @ViewBuilder private var content: some View {
        switch row.status {
        case let .choice(isOn):
            MarkBox(title: row.title, isOn: isOn, action: onToggle)
        case .refused:
            Rectangle()
                .fill(.textTertiary)
                .frame(width: Self.skipSize.width, height: Self.skipSize.height)
        case .waiting:
            Circle()
                .strokeBorder(.textTertiary)
                .frame(width: Self.waitingSize, height: Self.waitingSize)
                .accessibilityLabel(Text(.cleanupStatusWaiting))
        case .running:
            ProgressView()
                .controlSize(.mini)
        case .done:
            Image(systemName: "checkmark.circle")
                .foregroundStyle(.safetySafe)
                .accessibilityLabel(Text(.historyStateTrashed))
        case .removed:
            Image(systemName: "checkmark.circle")
                .foregroundStyle(.safetySafe)
                .accessibilityLabel(Text(.historyStateRemoved))
        case .returned:
            Image(systemName: "arrow.uturn.backward")
                .foregroundStyle(.safetySafe)
                .accessibilityHidden(true)
        case .failed:
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(.safetyRisky)
                .accessibilityLabel(Text(.historyStateFailed))
        }
    }
}
