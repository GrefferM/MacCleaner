import Cleanup
import Core
import Foundation
import Observation

@Observable
final class CleanupStore {
    private(set) var marked: Set<Finding.ID> = []
    private(set) var moved: [CleanupEntry.ID: CleanupEntry] = [:]
    private(set) var session: CleanupSession?

    @ObservationIgnored let scans: ScanStore
    @ObservationIgnored private let cleaner: any Cleaning
    @ObservationIgnored private let apps: any RunningApps

    init(scans: ScanStore, cleaner: any Cleaning, apps: any RunningApps) {
        self.scans = scans
        self.cleaner = cleaner
        self.apps = apps
    }

    var trashed: [ScannerID: Int64] {
        moved.values.reduce(into: [:]) { $0[$1.scanner, default: 0] += $1.size }
    }

    var markedFindings: [Finding] {
        guard !marked.isEmpty else { return [] }

        return scans.findings.leaves.filter { marked.contains($0.id) }
    }

    func runningApps(of finding: Finding) -> [String] {
        finding.command == nil || finding.command?.package != nil ? apps.names(of: finding.owner) : []
    }

    func toggle(_ finding: Finding) {
        guard finding.markObstacle == nil else { return }

        marked.formSymmetricDifference([finding.id])
    }

    func markSafe(_ ids: [Finding.ID]) {
        let candidates = Set(ids)

        let safe = scans.findings.leaves.filter { finding in
            candidates.contains(finding.id) && finding.isSafeToMark && runningApps(of: finding).isEmpty
        }

        marked.formUnion(safe.map(\.id))
    }

    func setMarked(_ ids: Set<Finding.ID>) {
        marked = ids
    }

    func clear() {
        marked = []
    }

    func scanStarted(_ ids: [ScannerID]) {
        moved = moved.filter { !ids.contains($0.value.scanner) }
    }

    func scanFinished() {
        marked.formIntersection(scans.findings.leaves.map(\.id))
    }

    func open() {
        open(markedFindings)
    }

    func open(_ findings: [Finding]) {
        guard !findings.isEmpty, session == nil else { return }

        let running = Dictionary(findings.map { ($0.id, runningApps(of: $0)) }) { first, _ in first }

        session = CleanupSession(findings: findings, running: running, cleaner: cleaner)
    }

    func close() {
        guard let session else { return }

        let done = session.trashedEntries
        let paths = Set(done.compactMap(\.original?.components))
        let removed = Set(session.removedEntries.map(\.findingID))

        let gone = session.findings.filter { finding in
            guard finding.command == nil else { return removed.contains(finding.id) }

            return finding.paths.allSatisfy { paths.contains($0.components) }
        }
        .map(\.id)

        for entry in done {
            moved[entry.id] = entry
        }

        marked.subtract(gone)
        scans.hide(Set(gone))
        scans.refreshVolume()
        self.session = nil
    }

    func reconcile(_ entries: [CleanupEntry], present: Set<CleanupEntry.ID>) {
        let left = entries.filter { moved[$0.id] != nil && !present.contains($0.id) }

        guard !left.isEmpty else { return }

        for entry in left {
            moved[entry.id] = nil

            if entry.isRestored, entry.isAttachment != true {
                scans.show(entry.findingID)
            }
        }

        scans.refreshVolume()
    }
}
