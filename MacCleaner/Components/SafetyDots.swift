import Core
import SwiftUI

struct SafetyDots: View {
    let counts: [Safety: Int]

    private static let gap: CGFloat = 10
    private static let dotSize: CGFloat = 7

    var body: some View {
        HStack(spacing: Self.gap) {
            ForEach(Safety.allCases.filter { counts[$0, default: 0] > 0 }, id: \.self) { safety in
                HStack(spacing: Spacing.tight) {
                    Circle()
                        .fill(safety.tint)
                        .frame(width: Self.dotSize, height: Self.dotSize)

                    Text(counts[safety, default: 0], format: .number)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(label(for: safety)))
            }
        }
        .font(.detail)
        .monospacedDigit()
        .foregroundStyle(.textSecondary)
    }

    private func label(for safety: Safety) -> LocalizedStringResource {
        .safetyCount(level: String(localized: safety.title), count: counts[safety, default: 0])
    }
}

#Preview("Light") {
    SafetyDots(counts: [.safe: 12, .review: 9, .risky: 3])
        .padding(Spacing.large)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    SafetyDots(counts: [.review: 9, .protected: 41])
        .padding(Spacing.large)
        .preferredColorScheme(.dark)
}
