import AppKit
import Cleanup
import Core
import SwiftUI

struct ShellView: View {
    @Environment(ScanStore.self) private var store
    @Environment(CleanupStore.self) private var cleanup
    @Environment(HistoryStore.self) private var history
    @Environment(ServiceStore.self) private var services
    @State private var selection: Screen?
    @State private var isInspectorPresented = true
    @State private var isCompact = false
    @State private var searchText = ""
    @State private var focus: Finding.ID?
    @State private var selectedFinding: Finding.ID?
    @State private var selectedEntry: CleanupEntry.ID?
    @State private var safetyFilter: Safety?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    nonisolated private static let compactWidth: CGFloat = 1100

    init(
        screen: Screen = .overview,
        filter: Safety? = nil,
        search: String = "",
        focus: Finding.ID? = nil
    ) {
        _selection = State(initialValue: screen)
        _safetyFilter = State(initialValue: filter)
        _searchText = State(initialValue: search)
        _focus = State(initialValue: focus)
        _selectedFinding = State(initialValue: focus)
    }

    private var screen: Screen { selection ?? .overview }

    private var canShowInspector: Bool { screen.hasInspector && !isCompact }
    private var isInspectorShown: Bool { isInspectorPresented && canShowInspector }

    private var inspected: Finding? {
        guard let selectedFinding else { return nil }

        return store.findings.flatMap { [$0] + ($0.children ?? []) }.first { $0.id == selectedFinding }
    }

    private var marks: FindingMarks {
        FindingMarks(
            marked: cleanup.marked,
            runningApps: cleanup.runningApps,
            toggle: cleanup.toggle,
            toggleAll: cleanup.toggleAll
        )
    }

    private var serviceActions: ServiceActions {
        ServiceActions(
            busy: services.busy,
            failures: services.failures,
            toggle: toggleService,
            copy: FileActions.copy,
            openLoginItems: AccessActions.openLoginItems
        )
    }

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection)
                .toolbar(removing: .sidebarToggle)
                .navigationSplitViewColumnWidth(min: 210, ideal: 220, max: 240)
        } detail: {
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    if let id = screen.scannerID, let size = cleanup.trashed[id] {
                        TrashBanner(
                            size: size,
                            onOpenTrash: FileActions.openTrash,
                            onHistory: { selection = .history }
                        )
                        .padding([.horizontal, .top], Spacing.large)
                        .transition(.opacity.combined(with: .offset(y: -Spacing.small)))
                    }

                    detail
                        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)

                    if screen != .history {
                        CleanupBar()
                    }
                }
                .environment(\.searchQuery, searchText)
                .animation(Motion.animation(Motion.standard, reduceMotion: reduceMotion), value: cleanup.trashed)

                if isInspectorShown {
                    ShellInspector(
                        finding: inspected,
                        entry: selectedEntry,
                        showsHistory: screen == .history,
                        onRestore: restore
                    )
                    .transition(.move(edge: .trailing))
                }
            }
            .environment(\.findingMarks, marks)
            .environment(\.serviceActions, serviceActions)
            .animation(Motion.animation(Motion.standard, reduceMotion: reduceMotion), value: isInspectorShown)
            .background(.bgWindow)
            .navigationTitle(Text(screen.title))
            .navigationSubtitle(screen == .history ? String(localized: screen.summary) : store.subtitle)
            .searchable(text: $searchText, placement: .toolbar, prompt: Text(.shellSearch))
            .toolbar {
                ShellToolbar(
                    scanTitle: screen.scanTitle,
                    scanChoices: screen.scannerID == nil ? Screen.scanners : [],
                    showsScan: screen != .history,
                    canScan: store.canScan(screen.scannerIDs),
                    filter: screen == .disk || screen == .report ? $safetyFilter : nil,
                    isScanning: store.isScanning,
                    hasInspector: canShowInspector,
                    isInspectorPresented: $isInspectorPresented,
                    canScanScreen: { store.canScan($0.scannerIDs) },
                    onScan: scan,
                    onScanScreen: { store.scan($0.scannerIDs) },
                    onStop: store.stop
                )
            }
        }
        .onChange(of: selection) { _, screen in
            guard inspected.map(\.scanner) != screen?.scannerID else { return }

            focus = nil
            selectedFinding = nil
        }
        .onGeometryChange(for: Bool.self) { proxy in
            proxy.size.width < Self.compactWidth
        } action: { isCompact in
            self.isCompact = isCompact
        }
        .task {
            for await _ in NotificationCenter.default.notifications(named: NSApplication.didBecomeActiveNotification) {
                store.refreshAccess()

                await refreshHistory()
            }
        }
        .sheet(item: Binding { cleanup.session } set: { _ in }) { session in
            CleanupSheet(session: session, onClose: closeCleanup)
        }
        .onChange(of: store.isScanning) { _, isScanning in
            if isScanning {
                cleanup.scanStarted(store.scanningIDs)
            } else {
                cleanup.scanFinished()
            }
        }
        .task { await refreshHistory() }
        .focusedSceneValue(\.screenSelection, $selection)
        .frame(minWidth: 960, minHeight: 620)
    }

    @ViewBuilder private var detail: some View {
        switch screen {
        case .overview:
            OverviewView(onScan: scan, onOpen: { selection = $0 }, onFocus: open)
        case .disk:
            DiskView(focus: focus, selection: $selectedFinding, filter: $safetyFilter, onScan: scan)
                .padding(Spacing.large)
        case .background:
            BackgroundView(selection: $selectedFinding, onScan: scan)
                .padding(Spacing.large)
        case .installed:
            InstalledView(selection: $selectedFinding, onScan: scan)
                .padding(Spacing.large)
        case .leftovers:
            LeftoversView(selection: $selectedFinding, onScan: scan)
                .padding(Spacing.large)
        case .memory:
            MemoryView(selection: $selectedFinding, onScan: scan)
                .padding(Spacing.large)
        case .system:
            SystemView(onScan: scan)
                .padding(Spacing.large)
        case .report:
            ReportView(filter: safetyFilter, onScan: scan, onOpen: open)
                .padding(Spacing.large)
        case .history:
            HistoryView(selection: $selectedEntry, onRestore: restore)
                .padding(Spacing.large)
        }
    }

    private func closeCleanup() {
        cleanup.close()

        Task { await refreshHistory() }
    }

    private func restore(_ entries: [CleanupEntry]) {
        Task {
            await history.restore(entries)

            cleanup.reconcile(history.entries, present: history.present)

            if entries.contains(where: { $0.service != nil }) {
                await store.refresh(.background)
            }
        }
    }

    private func toggleService(_ finding: Finding) {
        Task {
            await services.toggle(finding)
            await refreshHistory()
        }
    }

    private func refreshHistory() async {
        await history.refresh()

        cleanup.reconcile(history.entries, present: history.present)
    }

    private func open(_ finding: Finding) {
        focus = finding.id
        selectedFinding = finding.id
        selection = Screen(finding.scanner)
    }

    private func scan() {
        store.scan(screen.scannerIDs)
    }
}
