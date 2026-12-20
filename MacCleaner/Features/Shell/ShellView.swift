import AppKit
import Core
import SwiftUI

struct ShellView: View {
    @Environment(ScanStore.self) private var store
    @State private var selection: Screen?
    @State private var isInspectorPresented = true
    @State private var isCompact = false
    @State private var searchText = ""
    @State private var focus: Finding.ID?
    @State private var selectedFinding: Finding.ID?
    @State private var safetyFilter: Safety?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    nonisolated private static let compactWidth: CGFloat = 1100

    init(screen: Screen = .overview, filter: Safety? = nil) {
        _selection = State(initialValue: screen)
        _safetyFilter = State(initialValue: filter)
    }

    private var screen: Screen { selection ?? .overview }

    private var canShowInspector: Bool { screen.hasInspector && !isCompact }
    private var isInspectorShown: Bool { isInspectorPresented && canShowInspector }

    private var inspected: Finding? {
        guard let selectedFinding else { return nil }

        return store.findings.flatMap { [$0] + ($0.children ?? []) }.first { $0.id == selectedFinding }
    }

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

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection)
                .toolbar(removing: .sidebarToggle)
                .navigationSplitViewColumnWidth(min: 210, ideal: 220, max: 240)
        } detail: {
            HStack(spacing: 0) {
                detail
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if isInspectorShown {
                    InspectorPane {
                        if let inspected {
                            FindingInspector(
                                finding: inspected,
                                symbol: Screen(inspected.scanner).symbol,
                                onReveal: { FileActions.reveal(inspected.paths) },
                                onCopy: { FileActions.copy(inspected.paths) }
                            )
                            .id(inspected.id)
                        } else {
                            InspectorPlaceholder()
                        }
                    }
                    .transition(.move(edge: .trailing))
                }
            }
            .animation(Motion.animation(Motion.standard, reduceMotion: reduceMotion), value: isInspectorShown)
            .background(.bgWindow)
            .navigationTitle(Text(screen.title))
            .navigationSubtitle(subtitle)
            .searchable(text: $searchText, placement: .toolbar, prompt: Text(.shellSearch))
            .toolbar {
                ShellToolbar(
                    scanTitle: screen.scanTitle,
                    scanChoices: screen.scannerID == nil ? Screen.scanners : [],
                    canScan: store.canScan(screen.scannerIDs),
                    filter: screen == .disk ? $safetyFilter : nil,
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
            }
        }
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
        case .system:
            SystemView(onScan: scan)
                .padding(Spacing.large)
        case .report:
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

    private func open(_ finding: Finding) {
        focus = finding.id
        selectedFinding = finding.id
        selection = Screen(finding.scanner)
    }

    private func scan() {
        store.scan(screen.scannerIDs)
    }
}
