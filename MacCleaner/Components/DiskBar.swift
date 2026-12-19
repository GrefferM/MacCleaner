import Core
import SwiftUI

struct DiskBar: View {
    struct Segment: Identifiable {
        let category: DiskCategory
        let bytes: Int64

        var id: DiskCategory { category }
    }

    let segments: [Segment]
    let volume: VolumeUsage
    var isThin = false

    private static let barHeight: CGFloat = 14
    private static let thinHeight: CGFloat = 8
    private static let gap: CGFloat = 2
    private static let headGap: CGFloat = 14
    private static let legendGap: CGFloat = 16
    private static let swatchSize: CGFloat = 8
    private static let swatchRadius: CGFloat = 2
    private static let swatchGap: CGFloat = 5

    var body: some View {
        VStack(alignment: .leading, spacing: Self.headGap) {
            GeometryReader { proxy in
                HStack(spacing: Self.gap) {
                    ForEach(segments) { segment in
                        Rectangle()
                            .fill(segment.category.color)
                            .frame(width: width(of: segment, in: proxy.size.width))
                    }
                }
            }
            .frame(height: isThin ? Self.thinHeight : Self.barHeight)
            .background(.bgSunken)
            .clipShape(.rect(cornerRadius: Radius.medium))
            .accessibilityHidden(true)

            if !isThin {
                HStack(spacing: Self.legendGap) {
                    ForEach(segments) { segment in
                        HStack(spacing: Self.swatchGap) {
                            RoundedRectangle(cornerRadius: Self.swatchRadius)
                                .fill(segment.category.color)
                                .frame(width: Self.swatchSize, height: Self.swatchSize)

                            Text(legend(for: segment))
                        }
                    }

                    Text(.diskBarFree(free: volume.available.fileSize, total: volume.total.fileSize))
                }
                .font(.detail)
                .monospacedDigit()
                .foregroundStyle(.textSecondary)
                .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
    }

    static func segments(for findings: [Finding]) -> [Segment] {
        DiskCategory.allCases.compactMap { category in
            let bytes = findings.filter { $0.category == category }.reduce(0) { $0 + ($1.size ?? 0) }

            return bytes > 0 ? Segment(category: category, bytes: bytes) : nil
        }
    }

    private func legend(for segment: Segment) -> LocalizedStringResource {
        .categorySize(category: String(localized: segment.category.title), size: segment.bytes.fileSize)
    }

    private func width(of segment: Segment, in available: CGFloat) -> CGFloat {
        guard volume.total > 0 else { return 0 }

        return max(0, available * CGFloat(segment.bytes) / CGFloat(volume.total) - Self.gap)
    }
}

#Preview("Light") {
    DiskBar(segments: DiskBarPreview.segments, volume: DiskBarPreview.volume)
        .padding(Spacing.large)
        .frame(width: 900)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    DiskBar(segments: DiskBarPreview.segments, volume: DiskBarPreview.volume)
        .padding(Spacing.large)
        .frame(width: 900)
        .preferredColorScheme(.dark)
}

private enum DiskBarPreview {
    static let segments = [
        DiskBar.Segment(category: .caches, bytes: 44_000_000_000),
        DiskBar.Segment(category: .docker, bytes: 54_000_000_000),
    ]

    static let volume = VolumeUsage(total: 494_000_000_000, available: 163_000_000_000)
}
