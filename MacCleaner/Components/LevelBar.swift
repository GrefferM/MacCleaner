import SwiftUI

struct LevelBar: View {
    let value: Double
    let tint: Color
    let track: Color

    private static let height: CGFloat = 6

    var body: some View {
        Capsule()
            .fill(track)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(tint)
                        .frame(width: proxy.size.width * min(1, max(0, value)))
                }
            }
            .frame(height: Self.height)
            .accessibilityHidden(true)
    }
}

#Preview("Light") {
    LevelBar(value: 0.7, tint: .textSecondary, track: .bgSunken)
        .frame(width: 120)
        .padding(Spacing.large)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    LevelBar(value: 0.7, tint: .textSecondary, track: .bgSunken)
        .frame(width: 120)
        .padding(Spacing.large)
        .preferredColorScheme(.dark)
}
