import SwiftUI

struct Hatching: View {
    private static let period: CGFloat = 5 * 2.0.squareRoot()
    private static let stroke: CGFloat = 1.5

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.bgSunken))

            var lines = Path()
            var offset = -size.height

            while offset < size.width {
                lines.move(to: CGPoint(x: offset, y: size.height))
                lines.addLine(to: CGPoint(x: offset + size.height, y: 0))
                offset += Self.period
            }

            context.stroke(lines, with: .color(.textTertiary), lineWidth: Self.stroke)
        }
    }
}
