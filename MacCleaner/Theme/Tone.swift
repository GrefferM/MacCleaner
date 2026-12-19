import SwiftUI

private struct Tone: ViewModifier {
    let color: Color

    @Environment(\.backgroundProminence) private var prominence

    func body(content: Content) -> some View {
        content.foregroundStyle(prominence == .increased ? AnyShapeStyle(.primary) : AnyShapeStyle(color))
    }
}

extension View {
    func tone(_ color: Color) -> some View {
        modifier(Tone(color: color))
    }
}
