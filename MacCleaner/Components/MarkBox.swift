import SwiftUI

struct MarkBox: View {
    let title: String
    let isOn: Bool
    var isMixed = false
    var obstacle: LocalizedStringResource?
    let action: () -> Void

    @Environment(\.backgroundProminence) private var prominence

    private static let size: CGFloat = 14
    private static let radius: CGFloat = 4
    private static let dash: [CGFloat] = [2.5, 2]
    private static let unavailableOpacity = 0.6
    private static let symbolFont = Font.system(size: 9, weight: .bold)

    private var isProminent: Bool { prominence == .increased }
    private var stroke: Color { isProminent ? .white : .textTertiary }
    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Self.radius) }

    var body: some View {
        if let obstacle {
            shape
                .strokeBorder(stroke, style: StrokeStyle(lineWidth: 1, dash: Self.dash))
                .frame(width: Self.size, height: Self.size)
                .opacity(Self.unavailableOpacity)
                .contentShape(.rect)
                .help(Text(obstacle))
                .accessibilityLabel(Text(verbatim: title))
                .accessibilityHint(Text(obstacle))
        } else {
            Button(action: action) {
                box.contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: title))
            .accessibilityValue(isMixed ? Text(.markMixed) : Text(verbatim: ""))
            .accessibilityAddTraits(isOn ? [.isToggle, .isSelected] : .isToggle)
        }
    }

    private var box: some View {
        ZStack {
            if isOn || isMixed {
                shape.fill(isProminent ? Color.white : .accentColor)

                Image(systemName: isMixed ? "minus" : "checkmark")
                    .font(Self.symbolFont)
                    .foregroundStyle(isProminent ? Color.accentColor : .white)
            } else {
                shape.fill(isProminent ? Color.clear : .bgCard)
                shape.strokeBorder(stroke)
            }
        }
        .frame(width: Self.size, height: Self.size)
    }
}

#Preview("Light") {
    MarkBoxGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    MarkBoxGallery()
        .preferredColorScheme(.dark)
}

private struct MarkBoxGallery: View {
    var body: some View {
        HStack(spacing: Spacing.medium) {
            MarkBox(title: "", isOn: true, action: {})
            MarkBox(title: "", isOn: false, isMixed: true, action: {})
            MarkBox(title: "", isOn: false, action: {})
            MarkBox(title: "", isOn: false, obstacle: .cleanupObstacleProtected, action: {})
        }
        .padding(Spacing.large)
    }
}
