import AppKit
import SwiftUI
import Testing

@Suite(.serialized)
struct IconSnapshots {
    private static let sizes: [CGFloat] = [256, 128, 64, 32, 16]

    @Test func appIcon() async throws {
        let icon = NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)

        let view = HStack(spacing: 24) {
            ForEach(Self.sizes, id: \.self) { size in
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: size, height: size)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)

        try await Snapshot.record(
            "app-icon",
            size: CGSize(width: 680, height: 300),
            isWindowed: false,
            content: view
        )
    }
}
