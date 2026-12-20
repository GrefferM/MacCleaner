import Core
import SwiftUI

struct ScannerTile: View {
    enum Footer: Equatable {
        case none
        case counts([Safety: Int])
        case progress(Double?)
    }

    let symbol: String
    let title: LocalizedStringResource
    let value: String?
    let caption: Text
    var isCaptionPath = false
    var footer: Footer = .none
    let action: () -> Void

    @State private var finishes = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let headerGap: CGFloat = 6
    private static let countsInset: CGFloat = 6

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.tight) {
                HStack(spacing: Self.headerGap) {
                    Image(systemName: symbol)
                        .imageScale(.small)
                        .foregroundStyle(.tint)
                        .symbolEffect(.bounce, value: finishes)

                    Text(title)
                        .foregroundStyle(.textSecondary)
                }
                .font(.callout.weight(.semibold))
                .lineLimit(1)

                Text(value ?? String(localized: .valueNone))
                    .font(.metric)
                    .monospacedDigit()
                    .foregroundStyle(value == nil ? .textTertiary : .textPrimary)
                    .lineLimit(1)
                    .numericChange(value)

                caption
                    .font(isCaptionPath ? .path : .detail)
                    .foregroundStyle(.textTertiary)
                    .lineLimit(1)
                    .truncationMode(isCaptionPath ? .middle : .tail)

                footerView
                    .transition(.opacity)
                    .animation(Motion.animation(Motion.standard, reduceMotion: reduceMotion), value: footer)
            }
            .padding(Spacing.medium)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .card()
            .contentShape(.rect(cornerRadius: Radius.large))
        }
        .buttonStyle(.plain)
        .onChange(of: footer) { old, new in
            guard case .progress = old, case .counts = new, !reduceMotion else { return }

            finishes += 1
        }
    }

    @ViewBuilder private var footerView: some View {
        switch footer {
        case .none:
            EmptyView()
        case let .counts(counts):
            SafetyDots(counts: counts)
                .padding(.top, Self.countsInset)
        case let .progress(fraction):
            Group {
                if let fraction {
                    ProgressView(value: fraction)
                } else {
                    ProgressView()
                }
            }
            .progressViewStyle(.linear)
            .controlSize(.small)
            .padding(.top, Spacing.small)
        }
    }
}

#Preview("Light") {
    ScannerTilePreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ScannerTilePreview()
        .preferredColorScheme(.dark)
}

private struct ScannerTilePreview: View {
    var body: some View {
        HStack(spacing: Spacing.medium) {
            ScannerTile(
                symbol: "internaldrive",
                title: .screenDiskTitle,
                value: nil,
                caption: Text(.screenDiskCaption),
                action: {}
            )

            ScannerTile(
                symbol: "internaldrive",
                title: .screenDiskTitle,
                value: Int64(27_300_000_000).fileSize,
                caption: Text(verbatim: "~/Library/Caches/JetBrains/RubyMine"),
                isCaptionPath: true,
                footer: .progress(0.62),
                action: {}
            )

            ScannerTile(
                symbol: "internaldrive",
                title: .screenDiskTitle,
                value: Int64(42_600_000_000).fileSize,
                caption: Text(.resultReclaimable),
                footer: .counts([.safe: 12, .review: 9, .risky: 3]),
                action: {}
            )
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(Spacing.large)
        .frame(width: 640)
    }
}
