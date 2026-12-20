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
    var decomposed: Int?
    var isThin = false
    var onSelect: ((DiskCategory) -> Void)?

    private static let barHeight: CGFloat = 14
    private static let thinHeight: CGFloat = 8
    private static let gap: CGFloat = 2
    private static let headGap: CGFloat = 14
    private static let legendGap: CGFloat = 16
    private static let legendLineGap: CGFloat = 6
    private static let swatchSize: CGFloat = 8
    private static let swatchRadius: CGFloat = 2
    private static let swatchGap: CGFloat = 5
    private static let categoryCount = DiskCategory.allCases.count

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isPartial: Bool { (decomposed ?? Self.categoryCount) < Self.categoryCount }

    private var unsorted: Int64 {
        guard isPartial else { return 0 }

        return max(0, volume.total - volume.available - segments.reduce(0) { $0 + $1.bytes })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Self.headGap) {
            GeometryReader { proxy in
                HStack(spacing: Self.gap) {
                    ForEach(segments) { segment in
                        Rectangle()
                            .fill(segment.category.color)
                            .frame(width: width(of: segment.bytes, in: proxy.size.width))
                            .contentShape(.rect)
                            .help(Text(legend(for: segment)))
                            .onTapGesture { onSelect?(segment.category) }
                            .transition(.grow)
                    }

                    if unsorted > 0 {
                        Hatching()
                            .frame(width: width(of: unsorted, in: proxy.size.width))
                            .help(Text(.diskBarUnsorted(size: unsorted.fileSize)))
                    }
                }
                .animation(Motion.animation(Motion.slow, reduceMotion: reduceMotion), value: segments.map(\.bytes))
            }
            .frame(height: isThin ? Self.thinHeight : Self.barHeight)
            .background(.bgSunken)
            .clipShape(.rect(cornerRadius: Radius.medium))
            .accessibilityHidden(true)

            if !isThin {
                legend
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var legend: some View {
        FlowLayout(spacing: Self.legendGap, lineSpacing: Self.legendLineGap) {
            ForEach(segments) { segment in
                item(Text(legend(for: segment))) {
                    RoundedRectangle(cornerRadius: Self.swatchRadius).fill(segment.category.color)
                }
            }

            if unsorted > 0 {
                item(Text(.diskBarUnsorted(size: unsorted.fileSize))) {
                    Hatching().clipShape(.rect(cornerRadius: Self.swatchRadius))
                }
            }

            Text(.diskBarFree(free: volume.available.fileSize, total: volume.total.fileSize))

            if isPartial, let decomposed {
                Text(.diskBarDecomposed(count: decomposed, total: Self.categoryCount))
                    .foregroundStyle(.textTertiary)
            }
        }
        .font(.detail)
        .monospacedDigit()
        .foregroundStyle(.textSecondary)
        .lineLimit(1)
    }

    static func segments(for findings: [Finding]) -> [Segment] {
        DiskCategory.allCases.compactMap { category in
            let bytes = findings.filter { $0.category == category }.reduce(0) { $0 + ($1.size ?? 0) }

            return bytes > 0 ? Segment(category: category, bytes: bytes) : nil
        }
    }

    private func item(_ label: Text, @ViewBuilder swatch: () -> some View) -> some View {
        HStack(spacing: Self.swatchGap) {
            swatch().frame(width: Self.swatchSize, height: Self.swatchSize)

            label
        }
    }

    private func legend(for segment: Segment) -> LocalizedStringResource {
        .categorySize(category: String(localized: segment.category.title), size: segment.bytes.fileSize)
    }

    private func width(of bytes: Int64, in available: CGFloat) -> CGFloat {
        guard volume.total > 0 else { return 0 }

        return max(0, available * CGFloat(bytes) / CGFloat(volume.total) - Self.gap)
    }
}

#Preview("Light") {
    DiskBar(segments: DiskBarPreview.segments, volume: DiskBarPreview.volume, decomposed: 2)
        .padding(Spacing.large)
        .frame(width: 900)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    DiskBar(segments: DiskBarPreview.segments, volume: DiskBarPreview.volume, decomposed: 2)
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
