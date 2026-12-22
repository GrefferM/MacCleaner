import SwiftUI

struct CleanupSheet: View {
    let session: CleanupSession
    let onClose: () -> Void

    @State private var toggled: Set<CleanupSection.Kind> = []
    @State private var contentHeight: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let width: CGFloat = 720
    private static let listLimit: CGFloat = 460
    private static let inset: CGFloat = 20
    private static let footerInset: CGFloat = 14
    private static let collapseLimit = 8

    var body: some View {
        VStack(spacing: 0) {
            CleanupHeader(session: session)
                .padding(.horizontal, Self.inset)
                .padding(.top, Self.inset)
                .padding(.bottom, Self.footerInset)

            Divider()

            if session.phase == .planning {
                ProgressView()
                    .controlSize(.small)
                    .padding(Spacing.extraLarge)
            } else {
                list
            }

            Divider()

            CleanupFooter(session: session, onClose: onClose, onRestoreAll: restoreAll)
                .padding(.horizontal, Self.inset)
                .padding(.vertical, Self.footerInset)
        }
        .frame(width: Self.width)
        .background(.bgWindow)
        .animation(Motion.animation(Motion.quick, reduceMotion: reduceMotion), value: session.finishedCount)
        .interactiveDismissDisabled()
        .task { await session.prepare() }
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(session.sections) { section in
                        CleanupSectionView(
                            section: section,
                            isExpanded: isExpanded(section),
                            onExpand: { toggled.formSymmetricDifference([section.kind]) },
                            onToggle: { session.toggle($0.id) }
                        )
                    }
                }
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { height in
                    contentHeight = height
                }
            }
            .frame(height: min(contentHeight, Self.listLimit))
            .onChange(of: session.finishedCount) {
                guard let current = session.sections.flatMap(\.rows).first(where: { $0.status == .running }) else {
                    return
                }

                proxy.scrollTo(current.id)
            }
        }
    }

    private func isExpanded(_ section: CleanupSection) -> Bool {
        let isOpen = section.kind != .level(.safe) || section.rows.count <= Self.collapseLimit

        return isOpen != toggled.contains(section.kind)
    }

    private func restoreAll() {
        Task { await session.restoreAll() }
    }
}
