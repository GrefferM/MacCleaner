import Cleanup
import Core
import Foundation
import Observation

@Observable
final class CleanupSession: Identifiable {
    enum Phase {
        case planning
        case confirming
        case running
        case finished
    }

    let id = UUID()
    let findings: [Finding]
    let running: [Finding.ID: [String]]

    private(set) var phase = Phase.planning
    private(set) var plan = CleanupPlan(items: [], refusals: [])
    private(set) var chosen: Set<CleanupItem.ID> = []
    private(set) var results: [CleanupItem.ID: CleanupEntry] = [:]
    private(set) var isStopping = false
    private(set) var showsProgress = false
    private(set) var failure: String?

    @ObservationIgnored private let cleaner: any Cleaning
    @ObservationIgnored private var task: Task<Void, Never>?

    private static let progressDelay = Duration.seconds(1)

    init(findings: [Finding], running: [Finding.ID: [String]], cleaner: any Cleaning) {
        self.findings = findings
        self.running = running
        self.cleaner = cleaner
    }

    var chosenItems: [CleanupItem] { plan.items.filter { chosen.contains($0.id) } }
    var scope: CleanupScope {
        let items = chosen.isEmpty ? plan.items : chosenItems
        let commands = items.count { $0.command != nil }

        return commands == 0 ? .trash : commands == items.count ? .permanent : .mixed
    }

    var hasEstimate: Bool { chosenItems.contains { $0.command?.isEstimate == true } }
    var hasOnlyPackages: Bool { chosenItems.compactMap(\.command).allSatisfy { $0.package != nil } }
    var chosenSize: Int64 { chosenItems.reduce(0) { $0 + $1.size } }
    var hasRisky: Bool { chosenItems.contains { $0.safety == .risky } }
    var runningNames: [String] { Set(running.values.flatMap(\.self)).sorted() }
    var trashedEntries: [CleanupEntry] { results.values.filter { $0.state == .trashed } }
    var trashedSize: Int64 { trashedEntries.reduce(0) { $0 + $1.size } }
    var removedEntries: [CleanupEntry] { results.values.filter { $0.state == .removed } }
    var removedSize: Int64 { removedEntries.reduce(0) { $0 + $1.size } }
    var restoredCount: Int { results.values.count { $0.isRestored } }
    var isRestored: Bool { trashedEntries.isEmpty && removedEntries.isEmpty && restoredCount > 0 }
    var finishedCount: Int { results.values.count { $0.state != .started } }
    var wasStopped: Bool { phase == .finished && finishedCount < chosen.count }

    func prepare() async {
        guard phase == .planning else { return }

        do {
            plan = try await cleaner.plan(findings)
            chosen = Set(plan.items.filter { running[$0.findingID, default: []].isEmpty }.map(\.id))
        } catch is CancellationError {
            return
        } catch {
            failure = error.localizedDescription
        }

        phase = .confirming
    }

    func toggle(_ id: CleanupItem.ID) {
        guard phase == .confirming, !isLocked(id) else { return }

        if chosen.remove(id) == nil {
            chosen.insert(id)
        } else {
            chosen.subtract(plan.items.filter { $0.requires == id }.map(\.id))
        }
    }

    func isLocked(_ item: CleanupItem) -> Bool {
        let isApp = item.requires != nil || item.url?.pathExtension == "app"
        let needsQuit = findings.contains { $0.id == item.findingID && $0.flags.contains(.needsQuit) }

        return (isApp || needsQuit) && !running[item.findingID, default: []].isEmpty
    }

    private func isLocked(_ id: CleanupItem.ID) -> Bool {
        plan.items.first { $0.id == id }.map(isLocked) ?? false
    }

    func start() {
        guard phase == .confirming, !chosen.isEmpty else { return }

        phase = .running
        task = Task { await run() }
    }

    func stop() {
        isStopping = true
        task?.cancel()
    }

    func restoreAll() async {
        for entry in trashedEntries {
            do {
                results[entry.itemID] = try await cleaner.restore(entry.id)
            } catch let obstacle as CleanupObstacle {
                failure = String(localized: obstacle.restoreText(entry.title))
            } catch {
                failure = error.localizedDescription
            }
        }
    }

    private func run() async {
        let progress = Task {
            try await Task.sleep(for: Self.progressDelay)
            showsProgress = true
        }

        do {
            try await cleaner.run(plan.confirmed(chosen)) { await self.record($0) }
        } catch {
            failure = error.localizedDescription
        }

        progress.cancel()
        phase = .finished
    }

    private func record(_ entry: CleanupEntry) {
        results[entry.itemID] = entry
    }
}
