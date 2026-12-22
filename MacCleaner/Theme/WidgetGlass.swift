import SwiftUI

struct WidgetGlass: ViewModifier {
    private static let radius: CGFloat = 28
    private static let hairline: CGFloat = 0.5
    private static let glow: CGFloat = 12
    private static let fill = 0.055
    private static let sheenOpacity = 0.06

    func body(content: Content) -> some View {
        content.background {
            ZStack {
                shape.fill(.white.opacity(Self.fill))

                VStack(spacing: 0) {
                    sheen(from: .top)
                    Spacer(minLength: 0)
                    sheen(from: .bottom)
                }
                .clipShape(shape)

                shape.strokeBorder(edge(.black, ends: 0, middle: 0.55), lineWidth: Self.hairline)

                shape.strokeBorder(edge(.white, ends: 0.36, middle: 0.06), lineWidth: Self.hairline * 2)
            }
        }
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Self.radius, style: .continuous) }

    private func sheen(from start: UnitPoint) -> some View {
        LinearGradient(
            colors: [.white.opacity(Self.sheenOpacity), .clear],
            startPoint: start,
            endPoint: start == .top ? .bottom : .top
        )
        .frame(height: Self.glow)
    }

    private func edge(_ color: Color, ends: Double, middle: Double) -> LinearGradient {
        LinearGradient(
            stops: [
                .init(color: color.opacity(ends), location: 0),
                .init(color: color.opacity(middle), location: 0.15),
                .init(color: color.opacity(middle), location: 0.85),
                .init(color: color.opacity(ends), location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

extension View {
    func widgetGlass() -> some View {
        modifier(WidgetGlass())
    }
}

extension ShapeStyle where Self == Color {
    static var widgetPrimary: Color { .white.opacity(0.78) }
    static var widgetSecondary: Color { .white.opacity(0.48) }
    static var widgetTrack: Color { .white.opacity(0.14) }
}
