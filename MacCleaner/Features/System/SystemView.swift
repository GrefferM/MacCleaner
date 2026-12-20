import Core
import SwiftUI

struct SystemView: View {
    @Environment(ScanStore.self) private var store
    let onScan: () -> Void

    var body: some View {
        let findings = store.findings(for: .system)

        if findings.isEmpty {
            ScanPlaceholder(
                screen: .system,
                state: store.states[.system] ?? .idle,
                nothingMessage: .systemNothingMessage,
                onScan: onScan
            )
        } else {
            let mismatched = findings.filter { $0.flags.contains(.runningDespiteDisabled) }
            let loading = findings.filter { $0.safety != .safe }

            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.large) {
                    HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
                        MetricView(value: loading.count.formatted(), caption: .systemMetricLoads)
                        MetricView(value: mismatched.count.formatted(), caption: .systemMetricMismatch)
                        MetricView(value: (findings.count - loading.count).formatted(), caption: .systemMetricNormal)
                    }

                    VStack(spacing: Spacing.medium) {
                        ForEach(loading + findings.filter { $0.safety == .safe }) { finding in
                            SettingCard(
                                finding: finding,
                                symbol: SystemPane.symbol(for: finding.id),
                                onOpen: SystemPane.url(for: finding.id).map { url in { SettingsActions.open(url) } }
                            )
                        }
                    }

                    Text(.systemNote)
                        .font(.callout)
                        .foregroundStyle(.textTertiary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
