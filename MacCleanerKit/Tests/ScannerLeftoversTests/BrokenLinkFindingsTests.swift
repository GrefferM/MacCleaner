import Core
import Foundation
@testable import ScannerLeftovers
import Testing

struct BrokenLinkFindingsTests {
    private static let home = URL(filePath: "/Users/developer")

    @Test func onlyLinksToMissingTargetsAreLeftovers() throws {
        let broken = URL(filePath: "/usr/local/bin/code")
        let working = URL(filePath: "/usr/local/bin/docker")
        let app = URL(filePath: "/Applications/Docker.app/Contents/Resources/bin/docker")

        var files = StubFiles(sizes: [app: 1], files: [broken: Data(), working: Data()])
        files.links = [
            broken.path(percentEncoded: false): URL(filePath: "/Applications/Vector Studio Code.app/Contents/code"),
            working.path(percentEncoded: false): app,
        ]

        let findings = BrokenLinkFindings(files: files, home: Self.home).collect()
        let code = try #require(findings.first)

        #expect(findings.count == 1)
        #expect(code.title == "code")
        #expect(code.subtitle == "/usr/local/bin/code → /Applications/Vector Studio Code.app/Contents/code")
        #expect(code.safety == .safe)
        #expect(code.owner == .missingApp("Vector Studio Code"))
    }
    @Test func linksInsideAppFoldersAreChecked() {
        let link = URL(filePath: "/Applications/Orbita/LayerView.app")
        var files = StubFiles(files: [link: Data()])

        files.links = [
            link.path(percentEncoded: false): URL(filePath: "/Applications/Orbita/Orbita.app/Contents/layerview.app"),
        ]

        let findings = BrokenLinkFindings(files: files, home: Self.home).collect()

        #expect(findings.map(\.title) == ["LayerView.app"])
        #expect(findings.first?.owner == .missingApp("Orbita"))
    }
}
