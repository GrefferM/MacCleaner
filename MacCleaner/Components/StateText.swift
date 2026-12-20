import Core
import SwiftUI

struct StateText: View {
    let finding: Finding?

    private static let font = Font.system(size: 12)
    private static let visibleLoad = 0.1

    private var text: String {
        guard let state = finding?.state else { return "" }

        if let cpu = finding?.load?.cpuPercent, state.isRunning, cpu >= Self.visibleLoad {
            return String(localized: .stateCpu(percent: (cpu / 100).formatted(.percent.precision(.fractionLength(1)))))
        }

        return String(localized: state.title)
    }

    var body: some View {
        Text(text)
            .font(Self.font)
            .tone(finding?.state?.isRunning == true ? .textPrimary : .textSecondary)
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}
