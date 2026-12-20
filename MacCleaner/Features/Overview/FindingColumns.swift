import Core
import SwiftUI

struct FindingColumns<Name: View, Scanner: View, Size: View, Safety: View>: View {
    @ViewBuilder let name: Name
    @ViewBuilder let scanner: Scanner
    @ViewBuilder let size: Size
    @ViewBuilder let safety: Safety

    private static var scannerWidth: CGFloat { 110 }
    private static var sizeWidth: CGFloat { 100 }
    private static var safetyWidth: CGFloat { 110 }

    var body: some View {
        HStack(spacing: Spacing.medium) {
            name.frame(maxWidth: .infinity, alignment: .leading)
            scanner.frame(width: Self.scannerWidth, alignment: .leading)
            size.frame(width: Self.sizeWidth, alignment: .trailing)
            safety.frame(width: Self.safetyWidth, alignment: .leading)
        }
        .padding(.horizontal, Spacing.medium)
    }
}
