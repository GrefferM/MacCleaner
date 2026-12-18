import Core
import Foundation
import Observation

@Observable
final class ScanStore {
    private(set) var states: [ScannerID: ScannerState] = [:]
    private(set) var findings: [Finding] = []
    private(set) var unreadable: [ScannerID: [UnreadablePath]] = [:]
    private(set) var lastScan: Date?
    private(set) var isScanning = false
    private(set) var hasFullDiskAccess: Bool

    @ObservationIgnored private let scanners: [ScannerID: any Scanning]
    @ObservationIgnored private let access: FullDiskAccess
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var lastProgress: [ScannerID: ContinuousClock.Instant] = [:]

    private static let progressInterval = Duration.milliseconds(100)

    init(scanners: [any Scanning], access: FullDiskAccess) {
        self.scanners = Dictionary(uniqueKeysWithValues: scanners.map { ($0.id, $0) })
        self.access = access
        hasFullDiskAccess = access.isGranted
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
        findings.removeAll { ids.contains($0.scanner) }
        isScanning = true
        task = Task {
            await withTaskGroup(of: Void.self) { group in
                for scanner in selected {
                    group.addTask { await self.run(scanner) }
                }
            }
            lastScan = .now
            isScanning = false
            task = nil
        }
    }

    func stop() {
        task?.cancel()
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
            findings.append(finding)
        case let .unreadable(path):
            unreadable[id, default: []].append(path)
        }
    }
}
