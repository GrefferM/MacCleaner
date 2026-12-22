import SwiftUI

struct Sparkline: View {
    let values: [Double]
    let capacity: Int

    private static let lineWidth: CGFloat = 1.5
    private static let fillOpacity = 0.18

    var body: some View {
        GeometryReader { proxy in
            let points = points(in: proxy.size)

            ZStack {
                area(points, height: proxy.size.height)
                    .fill(.foreground.opacity(Self.fillOpacity))

                line(points)
                    .stroke(
                        .foreground,
                        style: StrokeStyle(lineWidth: Self.lineWidth, lineCap: .round, lineJoin: .round)
                    )
            }
        }
        .accessibilityHidden(true)
    }

    private func points(in size: CGSize) -> [CGPoint] {
        let step = size.width / CGFloat(max(1, capacity - 1))
        let start = size.width - step * CGFloat(max(0, values.count - 1))
        let height = size.height - Self.lineWidth

        return values.enumerated().map { index, value in
            let level = CGFloat(min(1, max(0, value)))

            return CGPoint(x: start + step * CGFloat(index), y: Self.lineWidth / 2 + height * (1 - level))
        }
    }

    private func line(_ points: [CGPoint]) -> Path {
        Path { $0.addLines(points) }
    }

    private func area(_ points: [CGPoint], height: CGFloat) -> Path {
        guard let first = points.first, let last = points.last else { return Path() }

        return Path { path in
            path.addLines([CGPoint(x: first.x, y: height)] + points + [CGPoint(x: last.x, y: height)])
            path.closeSubpath()
        }
    }
}

#Preview("Light") {
    Sparkline(values: [0.1, 0.3, 0.2, 0.8, 0.5, 0.4], capacity: 10)
        .frame(width: 100, height: 28)
        .padding(Spacing.large)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    Sparkline(values: [0.1, 0.3, 0.2, 0.8, 0.5, 0.4], capacity: 10)
        .frame(width: 100, height: 28)
        .padding(Spacing.large)
        .preferredColorScheme(.dark)
}
