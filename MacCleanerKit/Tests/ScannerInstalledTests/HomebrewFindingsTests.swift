import Core
import Foundation
import Inventory
@testable import ScannerInstalled
import Testing
import TestSupport

struct HomebrewFindingsTests {
    private static let home = URL(filePath: "/Users/developer")
    private static let now = Date(timeIntervalSince1970: 1_797_724_800)
    private static let cellar = URL(filePath: "/opt/homebrew/Cellar")
    private static let caskroom = URL(filePath: "/opt/homebrew/Caskroom")
    private static let office = URL(filePath: "/Applications/OpenDesk.app")

    private func receipt(onRequest: Bool, time: Double) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["installed_on_request": onRequest, "time": time])
    }

    private func files() throws -> StubFiles {
        var sizes: [URL: Int64] = [:]
        var files: [URL: Data] = [:]
        let lines = try #require(String(bytes: try Bundle.module.fixture("cellar", "txt"), encoding: .utf8))

        for line in lines.split(separator: "\n") {
            let columns = line.split(separator: "\t").map(String.init)
            let version = Self.cellar.appending(path: "\(columns[0])/\(columns[1])")
            let isMediaKit = columns[0] == "mediakit"

            sizes[version] = 1_000_000
            files[version.appending(path: "INSTALL_RECEIPT.json")] = isMediaKit
                ? try Bundle.module.fixture("mediakit", "json")
                : try receipt(onRequest: columns[2] == "true", time: 1_790_000_000)
        }

        let oldLint = Self.cellar.appending(path: "swiftlint/0.60.0")
        sizes[oldLint] = 5_000_000
        files[oldLint.appending(path: "INSTALL_RECEIPT.json")] = try receipt(onRequest: true, time: 1_700_000_000)
        files[Self.cellar.appending(path: "pagekit/26.11.0/bin/pagetext")] = Data()
        files[Self.cellar.appending(path: "mediakit/9.0.1_1/bin/mediakit")] = Data()

        sizes[Self.caskroom.appending(path: "opendesk/26.8.2")] = 10_000
        files[Self.caskroom.appending(path: "opendesk/.metadata/INSTALL_RECEIPT.json")] =
            try Bundle.module.fixture("opendesk", "json")
        sizes[Self.office] = 900_000_000
        files[Self.office.appending(path: "Contents/Info.plist")] = try PropertyListSerialization.data(
            fromPropertyList: ["CFBundleIdentifier": "org.opendesk.script"],
            format: .xml,
            options: 0
        )
        sizes[Self.caskroom.appending(path: "projector/4.220.0")] = 50_000

        files[URL(filePath: "/opt/homebrew/bin/brew")] = Data()

        var stub = StubFiles(sizes: sizes, files: files)
        stub.used = [Self.office: Self.now.addingTimeInterval(-86_400)]
        stub.opened = [
            "/opt/homebrew/Cellar/pagekit/26.11.0/bin/pagetext": Self.now.addingTimeInterval(-400 * 86_400),
            "/opt/homebrew/Cellar/mediakit/9.0.1_1/bin/mediakit": Self.now.addingTimeInterval(-86_400),
        ]

        return stub
    }

    private func findings() async throws -> [Finding] {
        let files = try files()
        let brew = Homebrew(files: files, prefixes: [URL(filePath: "/opt/homebrew")])

        return try await HomebrewFindings(files: files, home: Self.home, now: Self.now).collect(brew)
    }

    private func finding(_ title: String) async throws -> Finding {
        try #require(try await findings().first { $0.title == title })
    }

    @Test func removalsNameExactPackage() async throws {
        let removals = try await [finding("pagekit"), finding("swiftlint"), finding("OpenDesk")].map(\.command)

        #expect(removals.map { $0?.commandLine } == [
            "brew uninstall --formula pagekit",
            "brew uninstall --formula --force swiftlint",
            "brew uninstall --cask opendesk",
        ])

        guard case .blocked = try await finding("projector").removal else {
            Issue.record("cask without receipt must be blocked")

            return
        }
    }

    @Test func requestedFormulasComeFirstThenCasksThenDependencies() async throws {
        let findings = try await findings()
        var groups: [String] = []

        for finding in findings where groups.last != finding.group {
            groups.append(finding.group)
        }

        #expect(groups == ["Формули, встановлені тобою", "Програми й утиліти з cask", "Залежності"])
        #expect(findings.filter { $0.group == "Формули, встановлені тобою" }.count == 5)
        #expect(findings.filter { $0.group == "Залежності" }.count == 5)
        #expect(findings.allSatisfy { $0.scanner == .installed && $0.source == .homebrew })
    }

    @Test func dependencyOfRequestedFormulaIsProtected() async throws {
        let framedec = try await finding("framedec")

        #expect(framedec.safety == .protected)
        #expect(framedec.facts[1].facts.first?.value == "mediakit")
        #expect(framedec.reclaimable == nil)
    }

    @Test func dependencyNobodyNeedsIsSafe() async throws {
        let keyring = try await finding("keyring")

        #expect(keyring.safety == .safe)
        #expect(keyring.reclaimable == keyring.size)
    }

    @Test func oldVersionsCanBeReclaimed() async throws {
        let lint = try await finding("swiftlint")

        #expect(lint.subtitle == "0.65.1, старих версій: 1")
        #expect(lint.size == 6_000_000)
        #expect(lint.reclaimable == 5_000_000)
        #expect(lint.safety == .review)
    }

    @Test func formulaNotRunForMonthsIsUnused() async throws {
        let pagekit = try await finding("pagekit")

        #expect(pagekit.flags == [.unused])
        #expect(pagekit.reclaimable == pagekit.size)
        #expect(try await finding("mediakit").flags.isEmpty)
    }

    @Test func caskShowsItsApp() async throws {
        let office = try await finding("OpenDesk")

        #expect(office.owner == .apps([Owner.App(name: "OpenDesk", bundleID: "org.opendesk.script")]))
        #expect(office.size == 900_010_000)
        #expect(office.paths.last == Self.office)
        #expect(office.flags.isEmpty)

        let projector = try await finding("projector")

        #expect(projector.owner == .tool("projector"))
        #expect(projector.size == 50_000)
    }
}
