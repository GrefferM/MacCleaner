import Core
import Foundation
@testable import ScannerLeftovers
import Testing
import TestSupport

struct MissingAppFindingsTests {
    private static let home = URL(filePath: "/Users/developer")
    private static let library = home.appending(path: "Library")

    private func url(_ path: String) -> URL {
        Self.library.appending(path: path)
    }

    private func plist(_ identifier: String) throws -> Data {
        let info = ["CFBundleIdentifier": identifier]

        return try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
    }

    private func findings() async throws -> [Finding] {
        let docker = try PropertyListSerialization.data(
            fromPropertyList: ["CFBundleIdentifier": "com.docker.docker"],
            format: .xml,
            options: 0
        )

        var files = StubFiles(
            sizes: [
                url("Containers/com.mirrorbox.desktop.appstore"): 2_000_000_000,
                url("Group Containers/L1M2N3P4Q5.com.mirrorbox.desktop.appstore"): 700_000_000,
                url("Preferences/com.mirrorbox.desktop.appstore.plist"): 4_000,
                url("Containers/com.apple.Notes"): 10_000_000,
                url("Group Containers/group.com.contacts.family"): 1_000,
                url("Containers/com.postcards.Postcard"): 300_000_000,
                url("Preferences/com.docker.install.plist"): 1_000,
                url("Application Support/Arc"): 50_000_000,
                url("Application Support/com.ariasoftware.Aria"): 90_000_000,
                url("Preferences/jetbrains.ws.262.plist"): 1_000,
                url("Preferences/probe.detached-frames.0.plist"): 1_000,
                url("Group Containers/243LU875E5.groups.com.apple.podcasts"): 1_000,
                url("Containers/com.boxapp.BOX"): 5_000,
                url("Containers/com.boxapp.boxctl"): 1_000,
                url("Application Scripts/com.boxapp.BOX"): 1_000,
                url("HTTPStorages/com.ariasoftware.Aria.binarycookies"): 2_000,
            ],
            files: [
                URL(filePath: "/Applications/Docker.app/Contents/Info.plist"): docker,
                URL(filePath: "/Applications/RubyMine.app/Contents/Info.plist"): try plist("com.jetbrains.RubyMine"),
                URL(filePath: "/Applications/Probe Suite.app/Contents/Info.plist"): try plist("setupkit.x"),
            ]
        )

        files.changes = [url("Containers/com.mirrorbox.desktop.appstore").path(percentEncoded: false): .distantPast]

        let lookup = StubLookup(installed: ["com.postcards.Postcard"])

        return try await MissingAppFindings(files: files, apps: lookup, home: Self.home).collect()
    }

    @Test func tracesOfOneMissingAppBecomeOneRow() async throws {
        let findings = try await findings()

        let titles = ["com.mirrorbox.desktop.appstore", "com.ariasoftware.Aria", "com.boxapp.BOX"]

        #expect(findings.map(\.title) == titles)
        #expect(findings.last?.paths.count == 3)
        #expect(findings.first?.paths.count == 3)
        #expect(findings.first?.size == 2_700_004_000)
        #expect(findings.first?.reclaimable == findings.first?.size)
    }

    @Test func leftoverExplainsWhy() async throws {
        let mirrorbox = try #require(try await findings().first)

        #expect(mirrorbox.safety == .review)
        #expect(mirrorbox.flags == [.ownerMissing])
        #expect(mirrorbox.evidence.count == 2)
        #expect(mirrorbox.group == "Від видалених програм")
    }
}
