import SwiftUI

extension View {
    func numericChange(_ value: some Equatable) -> some View {
        modifier(NumericChange(value: value))
    }
}
