import Core
import Foundation
@testable import ScannerInstalled
import Testing
import TestSupport

struct NpmFindingsTests {
    private static let home = URL(filePath: "/Users/developer")
    private static let nvm = home.appending(path: ".nvm/versions/node/v20.20.2")
    private static let installed = Date(timeIntervalSince1970: 1_786_000_000)

    private func package(_ name: String, _ version: String) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["name": name, "version": version])
    }

    private func files() throws -> StubFiles {
        let modules = Self.nvm.appending(path: "lib/node_modules")
        let usrLocal = URL(filePath: "/usr/local/lib/node_modules")

        var stub = StubFiles(
            sizes: [
                modules.appending(path: "npm"): 10_000_000,
                modules.appending(path: "corepack"): 1_000_000,
                modules.appending(path: "@angular/cli"): 30_000_000,
                usrLocal.appending(path: "npm"): 11_000_000,
            ],
            files: [
                Self.nvm.appending(path: "bin/node"): Data(),
                modules.appending(path: "npm/package.json"): try package("npm", "10.8.2"),
                modules.appending(path: "corepack/package.json"): try package("corepack", "0.34.6"),
                modules.appending(path: "@angular/cli/package.json"): try package("@angular/cli", "21.0.0"),
                usrLocal.appending(path: "npm/package.json"): try package("npm", "11.17.0"),
            ]
        )

        stub.births = [
            Self.nvm.appending(path: "bin/node").path(percentEncoded: false): Self.installed,
            modules.appending(path: "npm").path(percentEncoded: false): Self.installed.addingTimeInterval(5),
            modules.appending(path: "corepack").path(percentEncoded: false): Self.installed.addingTimeInterval(4),
            modules.appending(path: "@angular/cli").path(percentEncoded: false):
                Self.installed.addingTimeInterval(86_400),
        ]

        return stub
    }

    @Test func packagesBundledWithNodeAreSkipped() async throws {
        let findings = try await NpmFindings(files: try files(), home: Self.home).collect()

        #expect(findings.map(\.title) == ["npm", "@angular/cli"])
        #expect(findings.last?.group == "Глобальні пакети npm у ~/.nvm/versions/node/v20.20.2")
        #expect(findings.last?.size == 30_000_000)
        #expect(findings.allSatisfy { $0.source == .npm && $0.safety == .review })
    }
}
