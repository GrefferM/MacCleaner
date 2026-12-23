import CoreGraphics
@testable import MacCleaner
import Testing

struct WidgetGridTests {
    private let grid = WidgetGrid(
        area: CGRect(x: 0, y: 30, width: 1_920, height: 1_050),
        occupied: [
            CGRect(x: 8, y: 38, width: 180, height: 180),
            CGRect(x: 188, y: 38, width: 180, height: 180),
            CGRect(x: 8, y: 218, width: 360, height: 180),
        ]
    )

    @Test func startsBelowWidgets() {
        #expect(grid.slot(near: grid.belowWidgets(), columns: 2, rows: 2) == CGPoint(x: 8, y: 398))
    }

    @Test func snapsToNearestFreeCell() {
        #expect(grid.slot(near: CGPoint(x: 30, y: 420), columns: 2, rows: 2) == CGPoint(x: 8, y: 398))
        #expect(grid.slot(near: CGPoint(x: 400, y: 60), columns: 2, rows: 2) == CGPoint(x: 368, y: 38))
        #expect(grid.slot(near: CGPoint(x: 5_000, y: 5_000), columns: 2, rows: 2) == CGPoint(x: 1_448, y: 578))
    }

    @Test func neverCoversWidgets() throws {
        let slot = try #require(grid.slot(near: CGPoint(x: 8, y: 38), columns: 2, rows: 2))

        #expect(slot == CGPoint(x: 368, y: 38) || slot == CGPoint(x: 8, y: 398))
    }

    @Test func worksWithoutWidgets() {
        let empty = WidgetGrid(area: grid.area, occupied: [])

        #expect(empty.slot(near: empty.belowWidgets(), columns: 2, rows: 2) == CGPoint(x: 8, y: 38))
    }

    @Test func ignoresTransparentWindows() {
        let widget = CGRect(x: 8, y: 218, width: 360, height: 180)
        let ghost = CGRect(x: -44, y: 676, width: 464, height: 284)

        let list: [[CFString: Any]] = [(widget, 1.0), (ghost, 0.0)].map { frame, alpha in
            [
                kCGWindowOwnerPID: pid_t(7),
                kCGWindowLayer: 1,
                kCGWindowAlpha: alpha,
                kCGWindowBounds: frame.dictionaryRepresentation as? [String: Any] ?? [:],
            ]
        }

        #expect(WidgetGrid.frames(in: list, owners: [7], level: 1) == [widget])
    }
}
