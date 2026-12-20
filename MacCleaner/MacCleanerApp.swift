import Core
import ScannerBackground
import ScannerDisk
import ScannerInstalled
import ScannerLeftovers
import ScannerSystem
import SwiftUI

@main
struct MacCleanerApp: App {
    @State private var store: ScanStore = {
        let files = ReadOnlyFS()
        let runner = ProcessRunner(files: files)

        return ScanStore(
            scanners: [
                DiskScanner(files: files, runner: runner),
                InstalledScanner(files: files, runner: runner),
                LeftoversScanner(files: files, runner: runner, apps: LaunchServicesLookup()),
                BackgroundScanner(files: files, runner: runner),
                SystemScanner(files: files, runner: runner),
            ],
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
        .commands {
            ScreenCommands()
        }
    }
}
