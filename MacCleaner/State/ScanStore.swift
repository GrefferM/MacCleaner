import Core
import Foundation
import Observation
import Storage

@Observable
final class ScanStore {
    private(set) var states: [ScannerID: ScannerState] = [:]
    private(set) var findings: [Finding] = []
    private(set) var unreadable: [ScannerID: [UnreadablePath]] = [:]
    private(set) var coverage: [DiskCategory: CoverageState] = [:]
    private(set) var lastScan: Date?
    private(set) var lastScanDuration: Duration?
    private(set) var scanStart: Date?
    private(set) var scanningIDs: [ScannerID] = []
    private(set) var isScanning = false
    private(set) var hasFullDiskAccess: Bool
    private(set) var volume: VolumeUsage?

    @ObservationIgnored private var scanned: [Finding] = []
    @ObservationIgnored private var hidden: Set<Finding.ID> = []
    @ObservationIgnored private let scanners: [ScannerID: any Scanning]
    @ObservationIgnored private let access: FullDiskAccess
    @ObservationIgnored private let volumes: any VolumeReading
    @ObservationIgnored private let archive: ScanArchiveStore?
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var lastProgress: [ScannerID: ContinuousClock.Instant] = [:]

    private static let progressInterval = Duration.milliseconds(100)

    init(
        scanners: [any Scanning],
        access: FullDiskAccess,
        volumes: any VolumeReading,
        archive: ScanArchiveStore? = nil
    ) {
        self.scanners = Dictionary(uniqueKeysWithValues: scanners.map { ($0.id, $0) })
        self.access = access
        self.volumes = volumes
        self.archive = archive
        hasFullDiskAccess = access.isGranted
        volume = try? volumes.usage(of: .homeDirectory)
    }

    var hasScanned: Bool { lastScan != nil || isScanning }

    var decomposedCount: Int { coverage.values.count { $0 == .checked } }

    var finishedCount: Int {
        scanningIDs.count { state(for: $0).isDone }
    }

    func state(for id: ScannerID) -> ScannerState {
        states[id] ?? .idle
    }

    func findings(for ids: [ScannerID]) -> [Finding] {
        findings.filter { ids.contains($0.scanner) }
    }

    func findings(for id: ScannerID) -> [Finding] {
        findings(for: [id])
    }

    func canScan(_ ids: [ScannerID]) -> Bool {
        ids.contains { scanners[$0] != nil }
    }

    func refreshAccess() {
        hasFullDiskAccess = access.isGranted
    }

    func scan(_ ids: [ScannerID]) {
        let selected = ids.compactMap { scanners[$0] }

        guard !selected.isEmpty, !isScanning else { return }

        let outdated = scanned.filter { ids.contains($0.scanner) }

        hidden.subtract(outdated.flatMap { [$0.id] + ($0.children ?? []).map(\.id) })
        scanned.removeAll { ids.contains($0.scanner) }
        findings.removeAll { ids.contains($0.scanner) }

        if ids.contains(.disk) {
            coverage = [:]
        }

        scanningIDs = selected.map(\.id)
        scanStart = .now
        isScanning = true

        let started = ContinuousClock.now

        task = Task {
            await withTaskGroup(of: Void.self) { group in
                for scanner in selected {
                    group.addTask { await self.run(scanner) }
                }
            }

            lastScan = .now
            lastScanDuration = ContinuousClock.now - started
            refreshVolume()
            isScanning = false
            task = nil
            save()
        }
    }

    func refresh(_ id: ScannerID) async {
        guard let scanner = scanners[id], !isScanning else { return }

        var fresh: [Finding] = []

        do {
            for try await event in scanner.scan() {
                if case let .finding(finding) = event {
                    fresh.append(finding)
                }
            }
        } catch {
            return
        }

        guard !isScanning else { return }

        scanned.removeAll { $0.scanner == id }
        scanned += fresh
        refilter()
        save()
    }

    func refreshVolume() {
        volume = try? volumes.usage(of: .homeDirectory)
    }

    func hide(_ ids: Set<Finding.ID>) {
        hidden.formUnion(ids)
        refilter()
        save()
    }

    func show(_ id: Finding.ID) {
        hidden.remove(id)
        refilter()
    }

    func stop() {
        task?.cancel()
    }

    func restore(files: any FileReading) {
        guard let saved = archive?.load(), !hasScanned else { return }

        states = saved.completed.mapValues { .finished(isComplete: $0) }
        scanned = saved.findings
        hidden = hasFullDiskAccess ? saved.missing(in: files) : []
        coverage = saved.coverage
        unreadable = saved.unreadable
        lastScan = saved.date
        lastScanDuration = saved.duration
        refilter()
    }

    private func save() {
        guard let archive, let lastScan else { return }

        let completed = states.compactMapValues { state -> Bool? in
            guard case let .finished(isComplete) = state else { return nil }

            return isComplete
        }

        let snapshot = ScanArchive(
            date: lastScan,
            duration: lastScanDuration,
            completed: completed,
            findings: findings.filter { completed[$0.scanner] != nil },
            coverage: coverage,
            unreadable: unreadable
        )

        Task { try? await archive.save(snapshot) }
    }

    private func refilter() {
        findings = scanned.compactMap { $0.without(hidden) }
    }

    private func run(_ scanner: any Scanning) async {
        let id = scanner.id

        states[id] = .scanning(path: nil, fraction: nil)
        unreadable[id] = []

        do {
            for try await event in scanner.scan() {
                apply(event, from: id)
            }

            states[id] = .finished(isComplete: !Task.isCancelled)
        } catch {
            states[id] = .failed(error.localizedDescription)
        }
    }

    private func apply(_ event: ScanEvent, from id: ScannerID) {
        switch event {
        case let .progress(path, fraction):
            let now = ContinuousClock.now

            if let last = lastProgress[id], now - last < Self.progressInterval { return }

            lastProgress[id] = now
            states[id] = .scanning(path: path, fraction: fraction)
        case let .finding(finding):
            scanned.append(finding)
            findings.append(finding)
        case let .unreadable(path):
            unreadable[id, default: []].append(path)
        case let .coverage(item):
            coverage[item.category] = item.state
        }
    }
}
