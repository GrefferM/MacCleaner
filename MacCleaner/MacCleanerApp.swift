import Core
import SwiftUI

@main
struct MacCleanerApp: App {
    @State private var store = ScanStore(
        scanners: [],
        access: FullDiskAccess(files: ReadOnlyFS())
    )

    var body: some Scene {
        Window("Mac Cleaner", id: "main") {
            ShellView()
                .environment(store)
        }
        .defaultSize(width: 1200, height: 780)
    }
}
