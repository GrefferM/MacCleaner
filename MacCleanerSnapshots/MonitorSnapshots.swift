import AppKit
import Core
@testable import MacCleaner
import Monitor
import Storage
import SwiftUI
import Testing

@Suite(.serialized)
struct MonitorSnapshots {
    @Test func card() async throws {
        let files = ReadOnlyFS()
        let load = LoadStore(monitor: LoadMonitor(runner: ProcessRunner(files: files)), volumes: files)
        let measuring = Task { await load.run() }

        try await Task.sleep(for: .seconds(40))

        measuring.cancel()

        #expect(load.processor.count >= 8)

        try await Snapshot.record(
            "monitor-card",
            size: CGSize(width: 360, height: 360),
            isWindowed: false,
            content: MonitorCard(load: load)
                .padding(WidgetGrid.margin)
                .background(Color(red: 26 / 255, green: 48 / 255, blue: 52 / 255))
                .environment(\.colorScheme, .dark)
        )
    }

    @Test func appWindows() throws {
        let lines = NSApp.windows.map {
            "\($0.identifier?.rawValue ?? "nil")\t\(type(of: $0))\t\($0.frame)\t\($0.level.rawValue)\t\($0.isVisible)"
        }

        try Snapshot.record(lines.joined(separator: "\n"), name: "app-windows")

        #expect(NSApp.windows.contains(where: MainWindow.owns))
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["REAL_SCAN"] == "1"))
    func realScanSurvivesRestart() async throws {
        let files = ReadOnlyFS()
        let runner = ProcessRunner(files: files)
        let access = FullDiskAccess(files: files)
        let archive = ScanArchiveStore(file: .temporaryDirectory.appending(path: "\(UUID().uuidString)/scan.json"))
        let scanners = RealScanners.all(files, runner)
        let first = ScanStore(scanners: scanners, access: access, volumes: files, archive: archive)

        first.scan(ScannerID.allCases)

        while first.isScanning {
            try await Task.sleep(for: .milliseconds(200))
        }

        try await Task.sleep(for: .seconds(2))

        let second = ScanStore(scanners: [], access: access, volumes: files, archive: archive)
        let started = ContinuousClock.now

        second.restore(files: files)

        let elapsed = ContinuousClock.now - started
        let cleanup = CleanupStore(scans: second, cleaner: StubCleaning(), apps: WorkspaceApps())
        let quickStarted = ContinuousClock.now
        let quick = cleanup.quick
        let quickElapsed = ContinuousClock.now - quickStarted
        let menu = quick.map { String(localized: $0.title) }.joined(separator: "\n")
        let header = "\(first.findings.count) \(second.findings.count) restore \(elapsed) quick \(quickElapsed)"

        try Snapshot.record("\(header)\n\(menu)", name: "real-restore")

        #expect(second.findings.count == first.findings.count)
        #expect(second.states == first.states)
    }
}
