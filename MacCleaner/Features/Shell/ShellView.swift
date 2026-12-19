import AppKit
import Core
import SwiftUI

struct ShellView: View {
    @Environment(ScanStore.self) private var store
    @State private var selection: Screen?
    @State private var isInspectorPresented = true
    @State private var isCompact = false
    @State private var isAwaitingRestart = false
    @State private var searchText = ""
    @State private var safetyFilter: Safety?

    nonisolated private static let compactWidth: CGFloat = 1100

    init(screen: Screen = .overview) {
        _selection = State(initialValue: screen)
    }

    private var screen: Screen { selection ?? .overview }

    private var canShowInspector: Bool { screen.hasInspector && !isCompact }

    private var showsAccessBanner: Bool { screen == .overview && !store.hasFullDiskAccess }

    private var subtitle: String {
        if store.isScanning { return "Сканується…" }
        guard let lastScan = store.lastScan else { return "Ще не сканувалось" }
        return "Останнє сканування \(lastScan.formatted(.relative(presentation: .named)))"
    }

    private var inspectorBinding: Binding<Bool> {
        Binding(
            get: { isInspectorPresented && canShowInspector },
            set: { isInspectorPresented = $0 }
        )
    }

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection, hasFullDiskAccess: store.hasFullDiskAccess)
                .navigationSplitViewColumnWidth(min: 210, ideal: 220, max: 240)
        } detail: {
            VStack(spacing: Spacing.large) {
                if showsAccessBanner {
                    AccessBanner(
                        isAwaitingRestart: isAwaitingRestart,
                        onOpenSettings: openPrivacySettings,
                        onRestart: relaunch
                    )
                }
                EmptyState(
                    symbol: screen.symbol,
                    title: "Ще не сканувалось",
                    message: screen.summary,
                    actionTitle: screen.scanTitle,
                    action: scan
                )
                .disabled(!store.canScan(screen.scannerIDs))
            }
            .padding(Spacing.large)
            .navigationTitle(screen.title)
            .navigationSubtitle(subtitle)
            .searchable(text: $searchText, placement: .toolbar, prompt: "Пошук")
            .toolbar {
                ShellToolbar(
                    scanTitle: screen.scanTitle,
                    canScan: store.canScan(screen.scannerIDs),
                    isScanning: store.isScanning,
                    canToggleInspector: canShowInspector,
                    safetyFilter: $safetyFilter,
                    isInspectorPresented: $isInspectorPresented,
                    onScan: scan,
                    onStop: store.stop
                )
            }
            .inspector(isPresented: inspectorBinding) {
                InspectorPlaceholder()
                    .inspectorColumnWidth(min: 300, ideal: 320, max: 340)
            }
        }
        .onGeometryChange(for: Bool.self) { proxy in
            proxy.size.width < Self.compactWidth
        } action: { isCompact in
            self.isCompact = isCompact
        }
        .task {
            for await _ in NotificationCenter.default.notifications(named: NSApplication.didBecomeActiveNotification) {
                store.refreshAccess()
            }
        }
        .frame(minWidth: 960, minHeight: 620)
    }

    private func scan() {
        store.scan(screen.scannerIDs)
    }

    private func openPrivacySettings() {
        AccessActions.openPrivacySettings()
        isAwaitingRestart = true
    }

    private func relaunch() {
        Task { await AccessActions.relaunch() }
    }
}
