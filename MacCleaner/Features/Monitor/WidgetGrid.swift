import CoreGraphics

struct WidgetGrid {
    static let cell: CGFloat = 180
    static let margin: CGFloat = 8

    let area: CGRect
    let occupied: [CGRect]

    private var anchor: CGPoint {
        occupied.first?.origin ?? CGPoint(x: area.minX + Self.margin, y: area.minY + Self.margin)
    }

    func slot(near point: CGPoint, columns: Int, rows: Int) -> CGPoint? {
        let size = CGSize(width: Self.cell * CGFloat(columns), height: Self.cell * CGFloat(rows))
        let lefts = starts(from: anchor.x, in: area.minX...area.maxX, length: size.width)
        let tops = starts(from: anchor.y, in: area.minY...area.maxY, length: size.height)

        return lefts.flatMap { x in tops.map { CGPoint(x: x, y: $0) } }
            .filter { origin in
                let slot = CGRect(origin: origin, size: size).insetBy(dx: Self.margin, dy: Self.margin)

                return !occupied.contains { $0.insetBy(dx: Self.margin, dy: Self.margin).intersects(slot) }
            }
            .min { distance($0, point) < distance($1, point) }
    }

    func belowWidgets() -> CGPoint {
        let left = occupied.map(\.minX).min() ?? anchor.x
        let bottom = occupied.filter { $0.minX < left + Self.cell }.map(\.maxY).max() ?? anchor.y

        return CGPoint(x: left, y: bottom)
    }

    private func starts(from anchor: CGFloat, in range: ClosedRange<CGFloat>, length: CGFloat) -> [CGFloat] {
        let first = anchor - ((anchor - range.lowerBound) / Self.cell).rounded(.down) * Self.cell

        return Array(stride(from: first, through: range.upperBound - length, by: Self.cell))
    }

    private func distance(_ one: CGPoint, _ other: CGPoint) -> CGFloat {
        hypot(one.x - other.x, one.y - other.y)
    }
}
