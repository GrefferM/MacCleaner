import AppKit
import Monitor
import SwiftUI

struct MonitorAppRow: View {
    let app: AppLoad

    private static let iconSize: CGFloat = 16
    private static let processorWidth: CGFloat = 40
    private static let memoryWidth: CGFloat = 70
    private static let font = Font.system(size: 12, weight: .medium)

    var body: some View {
        HStack(spacing: Spacing.small) {
            icon
                .frame(width: Self.iconSize, height: Self.iconSize)

            Text(app.name)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(app.processor.formatted(.percent.precision(.fractionLength(0))))
                .frame(width: Self.processorWidth, alignment: .trailing)

            Text(app.memory.memorySize)
                .foregroundStyle(.widgetSecondary)
                .frame(width: Self.memoryWidth, alignment: .trailing)
        }
        .font(Self.font)
        .monospacedDigit()
        .lineLimit(1)
        .foregroundStyle(.widgetPrimary)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var icon: some View {
        if app.url.pathExtension == "app" {
            Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path(percentEncoded: false)))
                .resizable()
                .grayscale(1)
        } else {
            Image(systemName: "gearshape")
                .foregroundStyle(.widgetSecondary)
        }
    }
}
