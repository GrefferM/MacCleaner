import SwiftUI

struct NumericChange<Value: Equatable>: ViewModifier {
    let value: Value

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .contentTransition(.numericText())
            .animation(Motion.animation(Motion.standard, reduceMotion: reduceMotion), value: value)
    }
}
