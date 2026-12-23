import Core
import Foundation
@testable import MacCleaner
import SwiftUI

struct ReadmeFixture {
    private static let highlight = CGRect(x: 10, y: 10.5, width: 200, height: 32)
    private static let diskRow: CGFloat = 74.5

    private let store: ScanStore
    private let cleanup: CleanupStore
    private let history: HistoryStore
    private let services: ServiceStore
    private let defaults = UserDefaults(suiteName: "readme")

    init() async throws {
        let cleaner = StubCleaning()

        store = ScanStore(
            scanners: ReadmeSample.scanners,
            access: FullDiskAccess(files: StubFiles(isAccessible: true)),
            volumes: StubVolumes(available: 312_000_000_000)
        )
        cleanup = CleanupStore(scans: store, cleaner: cleaner, apps: StubApps())
        history = HistoryStore(cleaner: cleaner)
        services = ServiceStore(scans: store, cleaner: cleaner, apps: StubApps())

        store.scan(ScannerID.allCases)

        while store.isScanning {
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    func shell(_ screen: Screen, focus: Finding.ID? = nil) -> some View {
        environment(ShellView(screen: screen, focus: focus))
    }

    func sidebar(_ screen: Screen) -> some View {
        environment(
            SidebarView(selection: .constant(nil))
                .listStyle(.sidebar)
                .scrollContentBackground(.hidden)
                .background(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.primary.opacity(0.1))
                        .frame(width: Self.highlight.width, height: Self.highlight.height)
                        .offset(x: Self.highlight.minX, y: screen == .overview ? Self.highlight.minY : Self.diskRow)
                }
                .background(.bgSidebar)
        )
    }

    private func environment(_ view: some View) -> some View {
        view
            .environment(store)
            .environment(cleanup)
            .environment(history)
            .environment(services)
            .defaultAppStorage(defaults ?? .standard)
    }
}
