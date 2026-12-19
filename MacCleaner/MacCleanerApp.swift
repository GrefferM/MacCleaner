import Core
import ScannerDisk
import SwiftUI

@main
struct MacCleanerApp: App {
    @State private var store: ScanStore = {
        let files = ReadOnlyFS()

        return ScanStore(
            scanners: [DiskScanner(files: files, runner: ProcessRunner(files: files))],
            access: FullDiskAccess(files: files),
            volumes: files
        )
    }()

    var body: some Scene {
        Window(String(localized: .appName), id: "main") {
            ShellView()
                .environment(store)
        }
        .defaultSize(width: 1200, height: 780)
    }
}
