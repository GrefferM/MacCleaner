import SwiftUI

struct CleanupProgress: View {
    let done: Int
    let total: Int
    let size: Int64

    var body: some View {
        VStack(spacing: Spacing.tight) {
            ProgressView(value: Double(done), total: Double(total))
                .animation(.linear, value: done)

            HStack {
                Text(.cleanupCountPart(done: done, total: total))
                Spacer()
                Text(.cleanupProgressSize(size: size.fileSize))
            }
            .font(.callout)
            .monospacedDigit()
            .foregroundStyle(.textSecondary)
        }
    }
}
