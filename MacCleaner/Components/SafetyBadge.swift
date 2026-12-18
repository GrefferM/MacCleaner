import Core
import SwiftUI

struct SafetyBadge: View {
    let safety: Safety

    private static let height: CGFloat = 20
    private static let leadingInset: CGFloat = 5
    private static let trailingInset: CGFloat = 7

    var body: some View {
        HStack(spacing: Spacing.tight) {
            Image(systemName: safety.symbol)
                .imageScale(.small)
            Text(safety.title)
        }
        .font(.badge)
        .foregroundStyle(safety.tint)
        .padding(.leading, Self.leadingInset)
        .padding(.trailing, Self.trailingInset)
        .frame(height: Self.height)
        .background(safety.fill, in: .rect(cornerRadius: Radius.small))
        .fixedSize()
        .accessibilityElement(children: .combine)
    }
}

#Preview("Світла") {
    SafetyBadgeGallery()
        .preferredColorScheme(.light)
}

#Preview("Темна") {
    SafetyBadgeGallery()
        .preferredColorScheme(.dark)
}

private struct SafetyBadgeGallery: View {
    var body: some View {
        HStack(spacing: Spacing.small) {
            ForEach(Safety.allCases, id: \.self) { safety in
                SafetyBadge(safety: safety)
            }
        }
        .padding(Spacing.large)
    }
}
