import Core
@testable import MacCleaner
import SwiftUI

enum ShellFixture {
    static func shell(_ screen: Screen, hasFullDiskAccess: Bool = true) -> some View {
        let access = FullDiskAccess(files: StubFiles(isAccessible: hasFullDiskAccess))
        return ShellView(screen: screen)
            .environment(ScanStore(scanners: [], access: access))
    }
}
