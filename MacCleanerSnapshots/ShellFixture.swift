import Core
@testable import MacCleaner
import SwiftUI

enum ShellFixture {
    static func shell(
        _ screen: Screen,
        hasFullDiskAccess: Bool = true,
        scanners: [any Scanning] = [],
        filter: Safety? = nil,
        search: String = ""
    ) -> some View {
        let access = FullDiskAccess(files: StubFiles(isAccessible: hasFullDiskAccess))
        let store = ScanStore(scanners: scanners, access: access, volumes: StubVolumes())

        if !scanners.isEmpty {
            store.scan(scanners.map(\.id))
        }

        return ShellView(screen: screen, filter: filter, search: search)
            .environment(store)
    }
}
