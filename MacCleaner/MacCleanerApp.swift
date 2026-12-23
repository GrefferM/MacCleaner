import Cleanup
import Core
import Monitor
import ScannerBackground
import ScannerDisk
import ScannerInstalled
import ScannerLeftovers
import ScannerMemory
import ScannerSystem
import Storage
import SwiftUI

@main
struct MacCleanerApp: App {
    @State private var store: ScanStore
    @State private var cleanup: CleanupStore
    @State private var history: HistoryStore
    @State private var services: ServiceStore
    @State private var monitor: MonitorController
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    private static let folder = URL.applicationSupportDirectory.appending(path: "Mac Cleaner")

    init() {
        let files = ReadOnlyFS()
        let runner = ProcessRunner(files: files)
        let cleaner = CleanupRunner(
            files: files,
            trash: SystemTrash(),
            tools: ToolRunner(runner: runner, files: files),
            services: ServiceRunner(runner: runner, files: files),
            journal: CleanupJournal(file: Self.folder.appending(path: "cleanup.json"))
        )

        let store = ScanStore(
            scanners: [
                DiskScanner(files: files, runner: runner),
                InstalledScanner(files: files, runner: runner),
                LeftoversScanner(files: files, runner: runner, apps: LaunchServicesLookup()),
                BackgroundScanner(files: files, runner: runner),
                MemoryScanner(runner: runner, apps: WorkspaceAppLookup()),
                SystemScanner(files: files, runner: runner),
            ],
            access: FullDiskAccess(files: files),
            volumes: files,
            archive: ScanArchiveStore(file: Self.folder.appending(path: "scan.json"))
        )

        let monitor = MonitorController(load: LoadStore(monitor: LoadMonitor(runner: runner), volumes: files))

        store.restore(files: files)
        LoginLaunch.turnOnOnce()

        _store = State(initialValue: store)
        _cleanup = State(initialValue: CleanupStore(scans: store, cleaner: cleaner, apps: WorkspaceApps()))
        _history = State(initialValue: HistoryStore(cleaner: cleaner))
        _services = State(initialValue: ServiceStore(scans: store, cleaner: cleaner, apps: WorkspaceApps()))
        _monitor = State(initialValue: monitor)
        delegate.onLaunch = monitor.start
    }

    var body: some Scene {
        Window(String(localized: .appName), id: MainWindow.id) {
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

        MenuBarExtra(String(localized: .appName), systemImage: "gauge.medium") {
            StatusMenu(store: store, cleanup: cleanup, monitor: monitor)
        }
    }
}
