import AppKit
import SwiftUI

struct TreeGuide: View {
    let depth: Int
    let isLast: Bool
    let continuing: [Bool]
    let isExpanded: Bool
    let isLeaf: Bool
    var inset: CGFloat = 0

    static let indent: CGFloat = 16

    private static let center: CGFloat = 7.5
    private static let lineWidth: CGFloat = 1
    private static let chevronClearance: CGFloat = 7
    private static let leafStub: CGFloat = 14
    private static let selectedOpacity = 0.6

    @Environment(\.backgroundProminence) private var prominence

    private var color: Color {
        guard prominence == .increased else { return .treeLine }

        return Color(nsColor: .alternateSelectedControlTextColor).opacity(Self.selectedOpacity)
    }

    private func level(_ depth: Int) -> CGFloat { CGFloat(depth) * Self.indent + Self.center }

    var body: some View {
        Canvas { context, size in
            let middle = size.height / 2
            var path = Path()

            for (index, isContinuing) in continuing.enumerated() where isContinuing {
                path.move(to: CGPoint(x: level(index), y: 0))
                path.addLine(to: CGPoint(x: level(index), y: size.height))
            }

            if depth > 0 {
                let x = level(depth - 1)
                let end = CGFloat(depth) * Self.indent + (isLeaf ? Self.leafStub : 0)

                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: isLast ? middle : size.height))
                path.move(to: CGPoint(x: x, y: middle))
                path.addLine(to: CGPoint(x: end, y: middle))
            }

            if isExpanded {
                path.move(to: CGPoint(x: level(depth), y: middle + Self.chevronClearance))
                path.addLine(to: CGPoint(x: level(depth), y: size.height))
            }

            context.stroke(path, with: .color(color), lineWidth: Self.lineWidth)
        }
        .frame(width: CGFloat(depth + 2) * Self.indent)
        .padding(.vertical, -inset)
        .accessibilityHidden(true)
    }
}
