import Cleanup
import Core
@testable import MacCleaner
import SwiftUI
import Testing

@Suite(.serialized)
struct CleanupSnapshots {
    private static let size = CGSize(width: 760, height: 700)

    private func session(_ findings: [Finding], _ cleaner: StubCleaning) -> CleanupSession {
        let running = Dictionary(uniqueKeysWithValues: findings.map {
            ($0.id, StubApps(running: ["RubyMine"]).names(of: $0.owner))
        })

        return CleanupSession(findings: findings, running: running, cleaner: cleaner)
    }

    private func record(_ name: String, _ session: CleanupSession, settle: Duration = .seconds(1)) async throws {
        let sheet = CleanupSheet(session: session, onClose: {})
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(.bgSunken)

        try await Snapshot.record(name, size: Self.size, isWindowed: false, settle: settle, content: sheet)
    }

    private func confirmed(_ findings: [Finding], _ cleaner: StubCleaning) async -> CleanupSession {
        let session = session(findings, cleaner)

        await session.prepare()

        session.start()

        return session
    }

    @Test func confirm() async throws {
        let findings = Array(CleanupSample.findings.prefix(3))

        try await record("cleanup-confirm", session(findings, StubCleaning(sample: CleanupSample.plan(findings))))
    }

    @Test func confirmMixed() async throws {
        let findings = CleanupSample.findings + [CleanupSample.archives]
        let plan = CleanupSample.plan(findings, refusals: CleanupSample.refusals)

        try await record("cleanup-confirm-mixed", session(findings, StubCleaning(sample: plan)))
    }

    @Test func progress() async throws {
        let findings = CleanupSample.findings
        let plan = CleanupSample.plan(findings)
        let cleaner = StubCleaning(sample: plan, failing: ["org.swift.swiftpm": .changed], pausesAfter: 3)

        try await record("cleanup-progress", confirmed(findings, cleaner), settle: .seconds(2))
    }

    @Test func result() async throws {
        let findings = CleanupSample.findings
        let plan = CleanupSample.plan(findings)
        let cleaner = StubCleaning(sample: plan, failing: ["org.swift.swiftpm": .changed, "DerivedData": .missing])

        try await record("cleanup-result", confirmed(findings, cleaner))
    }

    @Test func resultRestored() async throws {
        let findings = Array(CleanupSample.findings.prefix(1))
        let plan = CleanupSample.plan(findings)
        let item = try #require(plan.items.first)
        let returned = CleanupEntry(item, operation: UUID(), state: .restored(.now))
        let session = await confirmed(findings, StubCleaning(sample: plan, returned: returned))

        while session.phase != .finished {
            try await Task.sleep(for: .milliseconds(10))
        }

        await session.restoreAll()

        #expect(session.sections.map(\.kind) == [.restored])

        try await record("cleanup-restored", session)
    }

    @Test func confirmPermanent() async throws {
        let docker = CleanupSample.docker

        try await record("cleanup-confirm-permanent", session(docker, StubCleaning(sample: CleanupSample.plan(docker))))
    }

    @Test func confirmSimulators() async throws {
        let simulators = CleanupSample.simulators
        let cleaner = StubCleaning(sample: CleanupSample.plan(simulators))

        try await record("cleanup-confirm-simulators", session(simulators, cleaner))
    }

    @Test func confirmPackages() async throws {
        let packages = CleanupSample.packages
        let cleaner = StubCleaning(sample: CleanupSample.plan(packages))

        try await record("cleanup-confirm-packages", session(packages, cleaner))
    }

    @Test func confirmApp() async throws {
        let app = CleanupSample.app
        let plan = CleanupSample.appPlan

        try await record("cleanup-confirm-app", session([app], StubCleaning(sample: plan)))
    }

    @Test func dataIsUnmarkedWithItsApp() async throws {
        let app = CleanupSample.app
        let plan = CleanupSample.appPlan
        let session = session([app], StubCleaning(sample: plan))

        await session.prepare()

        #expect(session.chosen.count == 4)

        session.toggle(plan.items[1].id)
        #expect(session.chosen.count == 3)

        session.toggle(plan.items[0].id)
        #expect(session.chosen.isEmpty)
    }

    @Test func runningAppIsLocked() async throws {
        let app = CleanupSample.app
        let plan = CleanupSample.appPlan

        let session = CleanupSession(
            findings: [app],
            running: [app.id: [app.title]],
            cleaner: StubCleaning(sample: plan)
        )

        await session.prepare()

        plan.items.map(\.id).forEach(session.toggle)

        #expect(!plan.items.isEmpty)
        #expect(session.chosen.isEmpty)
    }

    @Test func confirmWithDocker() async throws {
        let findings = CleanupSample.docker + CleanupSample.findings.prefix(3)

        let cleaner = StubCleaning(sample: CleanupSample.plan(findings))

        try await record("cleanup-confirm-docker", session(findings, cleaner))
    }

    @Test func resultWithDocker() async throws {
        let findings = CleanupSample.docker + CleanupSample.findings.prefix(2)
        let cleaner = StubCleaning(sample: CleanupSample.plan(findings), failing: ["Образи": .remoteTool])

        try await record("cleanup-result-docker", confirmed(findings, cleaner))
    }

    @Test func dockerIsNeverMarkedInBulk() async throws {
        let fixture = await CleanupFixture(CleanupSample.docker + CleanupSample.findings)

        fixture.cleanup.markSafe(fixture.store.findings.map(\.id))

        #expect(fixture.cleanup.markedFindings.allSatisfy { $0.command == nil })
        #expect(fixture.cleanup.marked.count == 3)
    }

    @Test func bulkMarkSkipsRiskyAndProtected() async throws {
        let levels: [Safety] = [.safe, .review, .risky, .protected]

        let findings = levels.map { level in
            Finding(
                id: "\(level)",
                scanner: .disk,
                group: "a",
                title: "\(level)",
                summary: "a",
                paths: [URL(filePath: "/a/\(level)")],
                removal: .trash,
                proposal: SafetyProposal(level, because: "a")
            )
        }

        let fixture = await CleanupFixture(findings)

        fixture.mark("safe")
        fixture.cleanup.toggleAll(findings)

        #expect(fixture.cleanup.marked == ["safe", "review"])

        fixture.cleanup.toggleAll(findings)

        #expect(fixture.cleanup.marked.isEmpty)

        fixture.cleanup.toggleAll(Array(findings.suffix(2)))

        #expect(fixture.cleanup.marked == ["risky"])
    }

    @Test func groupsMarked() async throws {
        let fixture = await CleanupFixture(SampleFindings.docker + SampleFindings.developer)
        let xcode = fixture.store.findings.filter { $0.category == .xcode }

        fixture.cleanup.toggleAll(xcode)
        fixture.mark("disk..cache/projector")

        try await Snapshot.record("shell-disk-groups", settle: .seconds(2), content: fixture.shell(.disk, search: "i"))
    }

    @Test func removedByCommandLeavesTable() async throws {
        let docker = CleanupSample.docker
        let cleaner = StubCleaning(sample: CleanupSample.plan(docker), failing: ["Образи": .remoteTool])
        let fixture = await CleanupFixture(docker, cleaner: cleaner)

        docker.map(\.id).forEach(fixture.mark)

        try await fixture.clean()

        #expect(fixture.store.findings.map(\.title) == ["Образи"])
        #expect(fixture.cleanup.trashed.isEmpty)
    }

    @Test func diskMarked() async throws {
        let fixture = await CleanupFixture(SampleFindings.docker + SampleFindings.developer)

        for id in ["disk..cache/projector", "disk.Library/Caches/org.swift.swiftpm", "disk..cache/swiftbox"] {
            fixture.mark(id)
        }

        try await Snapshot.record("shell-disk-marked", settle: .seconds(1), content: fixture.shell(.disk, search: "i"))
    }

    @Test func diskNarrow() async throws {
        let fixture = await CleanupFixture(SampleFindings.docker + SampleFindings.developer)

        try await Snapshot.record(
            "shell-disk-narrow",
            size: CGSize(width: 1103, height: 700),
            settle: .seconds(1),
            content: fixture.shell(.disk, search: "i")
        )
    }

    @Test func diskAfter() async throws {
        let chosen = Array(CleanupSample.findings.prefix(3))
        let cleaner = StubCleaning(sample: CleanupSample.plan(chosen))
        let fixture = await CleanupFixture(CleanupSample.findings, cleaner: cleaner)

        chosen.map(\.id).forEach(fixture.mark)

        try await fixture.clean()

        #expect(fixture.store.findings.map(\.id) == CleanupSample.findings.dropFirst(3).map(\.id))
        #expect(fixture.cleanup.marked.isEmpty)
        #expect(fixture.cleanup.moved.count == 3)

        try await Snapshot.record("shell-disk-after", settle: .seconds(1), content: fixture.shell(.disk, search: "a"))
    }

    @Test func returnedOutsideAppComesBack() async throws {
        let chosen = Array(CleanupSample.findings.prefix(1))
        let fixture = await CleanupFixture(
            CleanupSample.findings,
            cleaner: StubCleaning(sample: CleanupSample.plan(chosen))
        )

        chosen.map(\.id).forEach(fixture.mark)

        try await fixture.clean()

        var entry = try #require(fixture.cleanup.moved.values.first)

        entry.state = .restored(nil)
        fixture.cleanup.reconcile([entry], present: [])

        #expect(fixture.store.findings.count == CleanupSample.findings.count)
        #expect(fixture.cleanup.trashed.isEmpty)
    }

    @Test func history() async throws {
        let cleaner = StubCleaning(history: CleanupSample.history, gone: ["com.globex.weightless"])
        let fixture = await CleanupFixture([], cleaner: cleaner)

        await fixture.history.refresh()

        await fixture.history.restore(fixture.history.entries.filter { $0.title == "DerivedData" })

        try await Snapshot.record("shell-history", settle: .seconds(1), content: fixture.shell(.history))
    }

    @Test func historyEmpty() async throws {
        try await Snapshot.record("shell-history-empty", content: ShellFixture.shell(.history))
    }
}
