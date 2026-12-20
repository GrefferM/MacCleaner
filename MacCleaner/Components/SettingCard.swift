import Core
import SwiftUI

struct SettingCard: View {
    let finding: Finding
    let symbol: String
    let onOpen: (() -> Void)?

    private static let iconSize: CGFloat = 32
    private static let iconRadius: CGFloat = 8
    private static let iconFont = Font.system(size: 15)
    private static let titleFont = Font.system(size: 13, weight: .semibold)
    private static let textFont = Font.system(size: 12)
    private static let padding: CGFloat = 14
    private static let rowGap: CGFloat = 4

    private var isActive: Bool { finding.safety != .safe && !finding.flags.contains(.runningDespiteDisabled) }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(alignment: .top, spacing: Spacing.medium) {
                Image(systemName: symbol)
                    .font(Self.iconFont)
                    .foregroundStyle(.tint)
                    .frame(width: Self.iconSize, height: Self.iconSize)
                    .background(.bgSunken, in: .rect(cornerRadius: Self.iconRadius))

                VStack(alignment: .leading, spacing: Self.rowGap) {
                    HStack(spacing: Spacing.small) {
                        Text(finding.title)
                            .font(Self.titleFont)
                            .foregroundStyle(.textPrimary)

                        if let status = finding.status {
                            StateChip(title: status, isActive: isActive)
                        }
                    }

                    Text(finding.summary)
                        .font(Self.textFont)
                        .foregroundStyle(.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let load = loadText {
                        Text(load)
                            .font(Self.textFont)
                            .foregroundStyle(.textTertiary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .trailing, spacing: Spacing.small) {
                    SafetyBadge(safety: finding.safety)
                        .help(finding.safetyReason)

                    if let onOpen {
                        Button(String(localized: .systemOpenSettings), action: onOpen)
                    }
                }
            }

            ForEach(finding.evidence, id: \.self) { alert in
                SettingAlert(text: alert)
                    .padding(.leading, Self.iconSize + Spacing.medium)
            }
        }
        .padding(Self.padding)
        .card()
    }

    private var loadText: String? {
        guard let load = finding.load else { return nil }

        let cpu = ((load.cpuPercent ?? 0) / 100).formatted(.percent.precision(.fractionLength(1)))
        let memory = (load.memoryBytes ?? 0).formatted(.byteCount(style: .memory))
        let size = finding.size.map { String(localized: .systemModelsLine(size: $0.fileSize)) }

        return ([String(localized: .systemLoadLine(cpu: cpu, memory: memory))] + [size].compactMap(\.self))
            .joined(separator: " · ")
    }
}
