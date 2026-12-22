import AppKit
import SwiftUI

struct SegmentPicker<Value: Hashable>: NSViewRepresentable {
    struct Item {
        let value: Value
        let title: LocalizedStringResource
    }

    let items: [Item]
    @Binding var selection: Value

    func makeCoordinator() -> SegmentTarget {
        SegmentTarget()
    }

    func makeNSView(context: Context) -> NSSegmentedControl {
        let control = NSSegmentedControl()

        control.trackingMode = .selectOne
        control.segmentDistribution = .fillProportionally
        control.target = context.coordinator
        control.action = #selector(SegmentTarget.select)
        control.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        return control
    }

    func updateNSView(_ control: NSSegmentedControl, context: Context) {
        context.coordinator.onSelect = { selection = items[$0].value }
        control.segmentCount = items.count

        for (index, item) in items.enumerated() {
            let title = String(localized: item.title)

            control.setLabel(title, forSegment: index)
            control.setToolTip(title, forSegment: index)
        }

        control.selectedSegment = items.firstIndex { $0.value == selection } ?? -1
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSSegmentedControl, context: Context) -> CGSize? {
        let ideal = nsView.intrinsicContentSize

        return CGSize(width: min(ideal.width, proposal.width ?? ideal.width), height: ideal.height)
    }
}

#Preview("Light") {
    SegmentPicker(
        items: [.init(value: 0, title: .actionScan), .init(value: 1, title: .actionStop)],
        selection: .constant(0)
    )
        .padding(Spacing.large)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    SegmentPicker(
        items: [.init(value: 0, title: .actionScan), .init(value: 1, title: .actionStop)],
        selection: .constant(0)
    )
        .padding(Spacing.large)
        .preferredColorScheme(.dark)
}
