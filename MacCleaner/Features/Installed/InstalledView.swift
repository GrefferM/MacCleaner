import Core
import SwiftUI

struct InstalledView: View {
    @Environment(ScanStore.self) private var store
    @Binding var selection: Finding.ID?
    let onScan: () -> Void

    @State private var segment: InstalledSegment?

    var body: some View {
        let findings = store.findings(for: .installed)
        let segments = InstalledSegment.allCases.filter { segment in findings.contains(where: segment.matches) }

        if let current = segment.flatMap({ segments.contains($0) ? $0 : nil }) ?? segments.first {
            let groups = FindingGroup.byGroup(findings.filter(current.matches))

            VStack(alignment: .leading, spacing: Spacing.large) {
                HStack(alignment: .lastTextBaseline, spacing: Spacing.extraLarge) {
                    MetricView(value: findings.count.formatted(), caption: .installedMetricTotal)
                    MetricView(
                        value: findings.filter(InstalledSegment.outside.matches).count.formatted(),
                        caption: .installedMetricOutside
                    )
                    MetricView(
                        value: findings.filter { $0.flags.contains(.unused) }.count.formatted(),
                        caption: .installedMetricUnused
                    )
                }

                Picker(String(localized: current.title), selection: Binding(get: { current }, set: { segment = $0 })) {
                    ForEach(segments, id: \.self) { segment in
                        let count = findings.filter(segment.matches).count

                        Text(.installedSegmentCount(title: String(localized: segment.title), count: count))
                            .tag(segment)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()

                if current == .outside {
                    InfoBanner(text: .installedOutsideBanner)
                }

                FindingTable(
                    groups: groups,
                    selection: $selection,
                    columns: .installed,
                    sortsGroups: false,
                    expanded: Set(groups.map(\.id))
                )
                .id(groups.map(\.id) + ["\(current)"])
            }
        } else {
            ScanPlaceholder(
                screen: .installed,
                state: store.states[.installed] ?? .idle,
                nothingMessage: .installedNothingMessage,
                onScan: onScan
            )
        }
    }
}

enum InstalledSegment: CaseIterable {
    case apps
    case homebrew
    case npm
    case pip
    case goTools
    case outside

    var title: LocalizedStringResource {
        switch self {
        case .apps: .installedSegmentApps
        case .homebrew: .installedSegmentHomebrew
        case .npm: .installedSegmentNpm
        case .pip: .installedSegmentPip
        case .goTools: .installedSegmentGo
        case .outside: .installedSegmentOutside
        }
    }

    func matches(_ finding: Finding) -> Bool {
        guard finding.category != .apps else { return self == .apps }

        return switch finding.source {
        case .appBundle, .appStore: self == .apps
        case .homebrew: self == .homebrew
        case .npm: self == .npm
        case .pip, .uvInstall: self == .pip
        case .goInstall: self == .goTools
        case .curlScript, .pkgInstaller, .gitClone, .manualCopy, .system, .unknown: self == .outside
        }
    }
}
