import Core
import Foundation
import Inventory
@testable import ScannerInstalled
import Testing
import TestSupport

struct PackageFindingsTests {
    private struct Package {
        let id: String
        let location: String
        let version: String
        let files: [String]
    }

    private static let packages = [
        Package(
            id: "org.nodejs.node.pkg",
            location: "/",
            version: "v24.19.0",
            files: [
                "usr", "usr/local", "usr/local/bin", "usr/local/bin/node", "usr/local/bin/corepack",
                "usr/local/include/node", "usr/local/include/node/v8.h",
            ]
        ),
        Package(
            id: "org.nodejs.npm.pkg",
            location: "/",
            version: "v24.19.0",
            files: ["usr/local/lib/node_modules/npm", "usr/local/lib/node_modules/npm/package.json"]
        ),
        Package(
            id: "org.opennet.client.pkg",
            location: "/Applications/OpenNet Connect/tmp/OpenNet Connect.app",
            version: "3.7.1",
            files: ["Contents", "Contents/Info.plist", "Contents/MacOS", "Contents/MacOS/OpenNet Connect"]
        ),
        Package(
            id: "org.opennet.client_uninstall.pkg",
            location: "/Applications/OpenNet Connect/Uninstall OpenNet Connect.app",
            version: "3.7.1",
            files: ["Contents", "Contents/Info.plist"]
        ),
        Package(
            id: "org.opennet.client_launch.pkg",
            location: "/",
            version: "3.7.1",
            files: ["Library/LaunchDaemons", "Library/LaunchDaemons/org.opennet.client.plist"]
        ),
        Package(id: "org.golang.go", location: "/usr/local", version: "go1.25.5", files: ["go", "go/bin", "go/bin/go"]),
        Package(id: "org.removed.tool", location: "/", version: "1.0", files: ["usr/local/bin/gone"]),
    ]

    private func runner() throws -> StubRunner {
        var outputs: [AllowedCommand: String] = [
            .packages: (Self.packages.map(\.id) + ["com.apple.pkg.CLTools_Executables"]).joined(separator: "\n"),
        ]

        for package in Self.packages {
            let id = try #require(PackageID(package.id))
            let info: [String: Any] = [
                "pkgid": package.id,
                "pkg-version": package.version,
                "install-location": package.location,
                "volume": "/",
                "install-time": 1_785_943_932,
            ]
            let plist = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)

            outputs[.packageInfo(id)] = String(bytes: plist, encoding: .utf8)
            outputs[.packageFiles(id)] = package.files.joined(separator: "\n")
        }

        return StubRunner(outputs: outputs)
    }

    private func findings() async throws -> [Finding] {
        let files = StubFiles(sizes: [
            URL(filePath: "/usr/local/bin/node"): 120_000_000,
            URL(filePath: "/usr/local/bin/corepack"): 1_000,
            URL(filePath: "/usr/local/include/node/v8.h"): 50_000,
            URL(filePath: "/usr/local/lib/node_modules/npm/package.json"): 2_000,
            URL(filePath: "/Applications/OpenNet Connect/OpenNet Connect.app"): 300_000_000,
            URL(filePath: "/Applications/OpenNet Connect/Uninstall OpenNet Connect.app/Contents/Info.plist"): 1_000,
            URL(filePath: "/Library/LaunchDaemons/org.opennet.client.plist"): 1_000,
            URL(filePath: "/usr/local/go/bin/go"): 250_000_000,
        ])
        let receipts = await PackageReceipt.all(runner: try runner())

        return try await PackageFindings(files: files, home: URL(filePath: "/Users/developer")).collect(receipts)
    }

    @Test func packagesOfOneVendorAreOneProduct() async throws {
        let findings = try await findings()

        #expect(findings.map(\.title) == ["go", "node", "OpenNet Connect"])
        #expect(findings.allSatisfy { $0.source == .pkgInstaller && $0.group == "Інсталятори .pkg" })
    }

    @Test func productIsNamedAfterItsCommand() async throws {
        let node = try #require(try await findings().first { $0.title == "node" })

        #expect(node.subtitle == "v24.19.0")
        #expect(node.size == 120_053_000)
        #expect(node.paths == [URL(filePath: "/usr/local/bin/node")])
        #expect(node.safety == .review)
    }

    @Test func productWithServicesIsRisky() async throws {
        let opennet = try #require(try await findings().first { $0.title == "OpenNet Connect" })

        #expect(opennet.safety == .risky)
        #expect(opennet.paths == [URL(filePath: "/Applications/OpenNet Connect/OpenNet Connect.app")])
        #expect(opennet.size == 300_002_000)
    }
}
