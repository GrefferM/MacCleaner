import Core
@testable import MacCleaner
import SwiftUI

enum ShellFixture {
    static func shell(
        _ screen: Screen,
        hasFullDiskAccess: Bool = true,
        scanners: [any Scanning] = [],
        filter: Safety? = nil,
        search: String = "",
        focus: Finding.ID? = nil
    ) -> some View {
        let access = FullDiskAccess(files: StubFiles(isAccessible: hasFullDiskAccess))
        let store = ScanStore(scanners: scanners, access: access, volumes: StubVolumes())

        if !scanners.isEmpty {
            store.scan(scanners.map(\.id))
        }

        let cleaner = StubCleaning()

        return ShellView(screen: screen, filter: filter, search: search, focus: focus)
            .environment(store)
            .environment(CleanupStore(scans: store, cleaner: cleaner, apps: StubApps()))
            .environment(HistoryStore(cleaner: cleaner))
            .environment(ServiceStore(scans: store, cleaner: cleaner, apps: StubApps()))
    }
}
