import Core
@testable import MacCleaner
import SwiftUI

struct CleanupFixture {
    let store: ScanStore
    let cleanup: CleanupStore
    let history: HistoryStore
    let services: ServiceStore

    private static let step = Duration.milliseconds(50)

    init(_ findings: [Finding], cleaner: StubCleaning = StubCleaning()) async {
        store = ScanStore(
            scanners: [StubScanner(id: .disk, findings: findings)],
            access: FullDiskAccess(files: StubFiles(isAccessible: true)),
            volumes: StubVolumes()
        )
        cleanup = CleanupStore(scans: store, cleaner: cleaner, apps: StubApps())
        history = HistoryStore(cleaner: cleaner)
        services = ServiceStore(scans: store, cleaner: cleaner, apps: StubApps())

        store.scan([.disk])

        while store.isScanning {
            try? await Task.sleep(for: Self.step)
        }
    }

    func mark(_ id: Finding.ID) {
        store.findings.leaves.filter { $0.id == id }.forEach(cleanup.toggle)
    }

    func clean() async throws {
        cleanup.open()

        let session = cleanup.session

        await session?.prepare()

        session?.start()

        while session?.phase == .running {
            try await Task.sleep(for: Self.step)
        }

        cleanup.close()
    }

    func shell(_ screen: Screen, search: String = "") -> some View {
        ShellView(screen: screen, search: search)
            .environment(store)
            .environment(cleanup)
            .environment(history)
            .environment(services)
    }
}
