import Core
import Foundation
import Storage
import Testing

struct ScanArchiveTests {
    private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)

    private func finding(
        _ id: String,
        paths: [URL] = [],
        removal: Removal = .trash,
        children: [Finding]? = nil,
        scanner: ScannerID = .disk
    ) -> Finding {
        Finding(
            id: id,
            scanner: scanner,
            group: "g",
            title: id,
            summary: "s",
            category: .caches,
            paths: paths,
            size: 10,
            reclaimable: 10,
            lastChange: .now,
            source: .homebrew,
            state: .running(pid: 4),
            facts: [FactSection("t", [Fact("a", "b")])],
            evidence: ["e"],
            flags: [.unused],
            owner: .apps([Owner.App(name: "A", bundleID: "a.b")]),
            children: children,
            removal: removal,
            proposal: SafetyProposal(.safe, because: "r")
        )
    }

    private func archive(_ findings: [Finding]) -> ScanArchive {
        ScanArchive(
            date: .now,
            duration: .seconds(12),
            completed: [.disk: true],
            findings: findings,
            coverage: [.caches: .checked, .docker: .skipped("off")],
            unreadable: [.disk: [UnreadablePath(path: "/a", reason: "b")]]
        )
    }

    @Test func survivesRestart() async throws {
        let volume = try #require(DockerVolumeName("data"))
        let child = finding("child", removal: .command(.dockerVolume(volume)))
        let store = ScanArchiveStore(file: folder.appending(path: "scan.json"))

        #expect(store.load() == nil)

        try await store.save(archive([finding("parent", removal: .parts, children: [child])]))

        let loaded = try #require(store.load())
        let parent = try #require(loaded.findings.first)

        #expect(loaded.duration == .seconds(12))
        #expect(loaded.completed == [.disk: true])
        #expect(loaded.coverage[.docker] == .skipped("off"))
        #expect(parent.safety == .safe)
        #expect(parent.state == .running(pid: 4))
        #expect(parent.children?.first?.removal == .command(.dockerVolume(volume)))
    }

    @Test func rejectsForgedNames() {
        let forged = Data(#"{"value":"--force"}"#.utf8)

        #expect(throws: DecodingError.self) { try JSONDecoder().decode(DockerVolumeName.self, from: forged) }
    }

    @Test func findsWhatIsGone() {
        let findings = [
            finding("here", paths: [URL.temporaryDirectory]),
            finding("gone", paths: [folder]),
            finding("pathless"),
        ]

        #expect(archive(findings).missing(in: ReadOnlyFS()) == ["gone"])
    }

    @Test func processesAreNotLostFiles() {
        let gone = [folder.appending(path: "gone")]
        let archive = archive([finding("file", paths: gone), finding("process", paths: gone, scanner: .memory)])

        #expect(archive.missing(in: ReadOnlyFS()) == ["file"])
    }
}
