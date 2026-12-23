import Core
import ScannerBackground
import ScannerDisk
import ScannerInstalled
import ScannerLeftovers
import ScannerMemory
import ScannerSystem

enum RealScanners {
    static func all(_ files: ReadOnlyFS, _ runner: ProcessRunner) -> [any Scanning] {
        [
            DiskScanner(files: files, runner: runner),
            InstalledScanner(files: files, runner: runner),
            LeftoversScanner(files: files, runner: runner, apps: LaunchServicesLookup()),
            BackgroundScanner(files: files, runner: runner),
            MemoryScanner(runner: runner, apps: WorkspaceAppLookup()),
            SystemScanner(files: files, runner: runner),
        ]
    }
}
