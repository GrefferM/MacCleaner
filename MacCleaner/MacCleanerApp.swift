import Cleanup
import Core
import ScannerBackground
import ScannerDisk
import ScannerInstalled
import ScannerLeftovers
import ScannerSystem
import SwiftUI

@main
struct MacCleanerApp: App {
    @State private var store: ScanStore
    @State private var cleanup: CleanupStore
    @State private var history: HistoryStore
    @State private var services: ServiceStore

    private static let journal = URL.applicationSupportDirectory.appending(path: "Mac Cleaner/cleanup.json")

    init() {
        let files = ReadOnlyFS()
        let runner = ProcessRunner(files: files)
        let cleaner = CleanupRunner(
            files: files,
            trash: SystemTrash(),
            tools: ToolRunner(runner: runner, files: files),
            services: ServiceRunner(runner: runner, files: files),
            journal: CleanupJournal(file: Self.journal)
        )

        let store = ScanStore(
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

        _store = State(initialValue: store)
        _cleanup = State(initialValue: CleanupStore(scans: store, cleaner: cleaner, apps: WorkspaceApps()))
        _history = State(initialValue: HistoryStore(cleaner: cleaner))
        _services = State(initialValue: ServiceStore(scans: store, cleaner: cleaner))
    }

    var body: some Scene {
        Window(String(localized: .appName), id: "main") {
            ShellView()
                .environment(store)
                .environment(cleanup)
                .environment(history)
                .environment(services)
        }
        .defaultSize(width: 1200, height: 780)
        .commands {
            ScreenCommands()
            MarkCommands(cleanup: cleanup)
        }
    }
}
