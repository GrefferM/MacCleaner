import SwiftUI

struct GrowTransition: ViewModifier {
    let scale: CGFloat

    func body(content: Content) -> some View {
        content.scaleEffect(x: scale, y: 1, anchor: .leading)
    }
}
