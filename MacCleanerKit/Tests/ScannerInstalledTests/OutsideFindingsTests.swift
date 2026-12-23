import Core
import Foundation
@testable import Inventory
@testable import ScannerInstalled
import Testing
import TestSupport

struct OutsideFindingsTests {
    private static let home = URL(filePath: "/Users/developer")

    private static let zshrc = """
        export PATH="/Users/developer/.opentool/bin:$PATH"
        # export PATH="$HOME/.old/bin:$PATH"
        export PATH='/Users/developer/.local/bin':"$PATH"
        export PATH="$HOME/development/canvasx/bin:$PATH"
        """

    private func url(_ path: String) -> URL {
        path.hasPrefix("~/") ? Self.home.appending(path: String(path.dropFirst(2))) : URL(filePath: path)
    }

    private func files() -> StubFiles {
        let sizes: [String: Int64] = [
            "~/.opentool": 223_000_000,
            "~/.pollux": 280_000_000,
            "~/.aida": 2_000,
            "~/.local/share/aida": 200_000_000,
            "~/development/canvasx": 900_000_000,
            "~/.opentool/bin/opentool": 223_000_000,
            "~/.pollux/bin/plx": 280_000_000,
            "~/.aida/settings.json": 1_000,
            "~/.aida/surfer/surfer-native-host": 1_000,
            "~/.local/share/aida/versions/2.1.351": 200_000_000,
            "~/.local/bin/aida": 1,
            "~/.local/bin/courier": 170_000_000,
            "~/.vspad/extensions/cli.js": 10,
            "~/.cache/tool/bin/run": 10,
            "~/.config/gh/hosts.yml": 10,
            "~/development/canvasx/bin/canvasx": 900_000_000,
            "~/development/canvasx/.git/HEAD": 1,
            "/usr/local/bin/node": 120_000_000,
            "/usr/local/bin/docker": 1,
            "/usr/local/bin/python3": 1,
            "/Applications/Vector Studio Code.app/Contents/Info.plist": 1,
            "/Applications/Aida.app/Contents/Info.plist": 1,
            "~/.ssh/id_ed25519": 1,
        ]
        var files: [URL: Data] = [url("~/.zshrc"): Data(Self.zshrc.utf8)]

        files[url("/Applications/Vector Studio Code.app/Contents/Info.plist")] = try? PropertyListSerialization.data(
            fromPropertyList: ["CFBundleIdentifier": "com.contoso.VSPad"],
            format: .xml,
            options: 0
        )

        let measured = Dictionary(uniqueKeysWithValues: sizes.map { (url($0.key), $0.value) })
        files[url("/Applications/Aida.app/Contents/Info.plist")] = try? PropertyListSerialization.data(
            fromPropertyList: ["CFBundleIdentifier": "com.aidalabs.aidadesktop"],
            format: .xml,
            options: 0
        )

        var stub = StubFiles(sizes: measured, files: files)

        stub.executables = Set([
            "~/.opentool/bin/opentool", "~/.pollux/bin/plx", "~/.aida/surfer/surfer-native-host",
            "~/.local/share/aida/versions/2.1.351", "~/.local/bin/courier", "~/.vspad/extensions/cli.js",
            "~/.cache/tool/bin/run", "~/development/canvasx/bin/canvasx", "/usr/local/bin/node", "~/.ssh/id_ed25519",
            "/Applications/Docker.app/Contents/Resources/bin/docker",
            "/Library/Frameworks/Python.framework/Versions/3.12/bin/python3",
        ].map { url($0).path(percentEncoded: false) })

        stub.links = [
            url("~/.local/bin/aida").path(percentEncoded: false): url("~/.local/share/aida/versions/2.1.351"),
            "/usr/local/bin/docker": url("/Applications/Docker.app/Contents/Resources/bin/docker"),
            "/usr/local/bin/python3": url("/Library/Frameworks/Python.framework/Versions/3.12/bin/python3"),
        ]

        return stub
    }

    private func findings() async throws -> [Finding] {
        let node = PackageReceipt(
            id: "org.nodejs.node.pkg",
            version: "v24.19.0",
            installed: nil,
            root: URL(filePath: "/"),
            paths: [URL(filePath: "/usr/local/bin/node")]
        )

        return try await OutsideFindings(files: files(), home: Self.home).collect(receipts: [node], claimed: [])
    }

    private func finding(_ title: String) async throws -> Finding {
        try #require(try await findings().first { $0.title == title })
    }

    @Test func onlyToolsOutsideManagersAreListed() async throws {
        let titles = Set(try await findings().map(\.title))

        #expect(titles == ["opentool", "plx", "aida", "courier", "canvasx"])
    }

    @Test func toolShowsItsShellTrace() async throws {
        let opentool = try await finding("opentool")

        #expect(opentool.source == .curlScript)
        #expect(opentool.facts[0].facts.last?.value == "~/.zshrc, рядок 1")
        #expect(try await finding("plx").facts[0].facts.last?.value == "немає")
    }

    @Test func dataFolderAndLinkJoinTheTool() async throws {
        let aida = try await finding("aida")

        #expect(aida.paths.count == 3)
        #expect(aida.size == 200_002_000)
        #expect(aida.subtitle == "~/.local/bin/aida")
        #expect(aida.facts[0].facts.last?.value == "~/.zshrc, рядок 3")
    }

    @Test func gitCloneAndLooseFileAreSeparate() async throws {
        #expect(try await finding("canvasx").source == .gitClone)
        #expect(try await finding("courier").source == .manualCopy)
    }
}
