import AppKit

final class SegmentTarget: NSObject {
    var onSelect: (Int) -> Void = { _ in }

    @objc func select(_ control: NSSegmentedControl) {
        guard control.selectedSegment >= 0 else { return }

        onSelect(control.selectedSegment)
    }
}
