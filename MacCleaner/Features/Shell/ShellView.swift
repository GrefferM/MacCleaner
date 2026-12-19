import AppKit
import SwiftUI

struct ShellView: View {
    @Environment(ScanStore.self) private var store
    @State private var selection: Screen?
    @State private var isInspectorPresented = true
    @State private var isCompact = false
    @State private var searchText = ""

    nonisolated private static let compactWidth: CGFloat = 1100

    init(screen: Screen = .overview) {
        _selection = State(initialValue: screen)
    }

    private var screen: Screen { selection ?? .overview }

    private var canShowInspector: Bool { screen.hasInspector && !isCompact }

    private var subtitle: String {
        if store.isScanning {
            let progress = LocalizedStringResource.shellSubtitleScanning(
                finished: store.finishedCount,
                total: store.scanningIDs.count
            )

            return String(localized: progress)
        }

        guard let lastScan = store.lastScan else { return String(localized: .stateNotScanned) }

        let when = lastScan.formatted(.relative(presentation: .named))

        guard let duration = store.lastScanDuration else { return String(localized: .shellSubtitleLast(when: when)) }

        let length = duration.formatted(.units(allowed: [.minutes, .seconds], width: .abbreviated))

        return String(localized: .shellSubtitleLastDuration(when: when, duration: length))
    }

    private var inspectorBinding: Binding<Bool> {
        Binding(
            get: { isInspectorPresented && canShowInspector },
            set: { isInspectorPresented = $0 }
        )
    }

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection)
                .toolbar(removing: .sidebarToggle)
                .navigationSplitViewColumnWidth(min: 210, ideal: 220, max: 240)
        } detail: {
            detail
                .background(.bgWindow)
                .navigationTitle(Text(screen.title))
                .navigationSubtitle(subtitle)
                .searchable(text: $searchText, placement: .toolbar, prompt: Text(.shellSearch))
                .toolbar {
                    ShellToolbar(
                        scanTitle: screen.scanTitle,
                        scanChoices: screen.scannerID == nil ? Screen.scanners : [],
                        canScan: store.canScan(screen.scannerIDs),
                        isScanning: store.isScanning,
                        hasInspector: canShowInspector,
                        isInspectorPresented: $isInspectorPresented,
                        canScanScreen: { store.canScan($0.scannerIDs) },
                        onScan: scan,
                        onScanScreen: { store.scan($0.scannerIDs) },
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

    @ViewBuilder private var detail: some View {
        switch screen {
        case .overview:
            OverviewView(onScan: scan, onOpen: { selection = $0 })
        case .disk:
            DiskView(onScan: scan)
                .padding(Spacing.large)
        case .installed, .leftovers, .background, .system, .report:
            EmptyState(
                symbol: screen.symbol,
                title: .stateNotScanned,
                message: Text(screen.summary),
                actionTitle: screen.scanTitle,
                action: scan
            )
            .disabled(!store.canScan(screen.scannerIDs))
            .padding(Spacing.large)
        }
    }

    private func scan() {
        store.scan(screen.scannerIDs)
    }
}
