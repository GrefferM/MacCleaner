import Core
import Foundation
@testable import ScannerDisk
import Testing
import TestSupport

struct AppFindingsTests {
    private let home = URL(filePath: "/Users/test")
    private let now = Date(timeIntervalSince1970: 1_797_000_000)

    private func app(_ path: String, _ id: String) throws -> (URL, Data) {
        let plist = ["CFBundleIdentifier": id, "CFBundleShortVersionString": "1.0"]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)

        return (URL(filePath: path).appending(path: "Contents/Info.plist"), data)
    }

    private func findings() async throws -> [Finding] {
        let sizes: [URL: Int64] = [
            URL(filePath: "/Applications/Xcode.app"): 12_000_000_000,
            URL(filePath: "/Applications/Old.app"): 800_000_000,
            URL(filePath: "/Applications/Tools/Never.app"): 50_000_000,
        ]

        let plists = try [
            app("/Applications/Xcode.app", "com.apple.dt.Xcode"),
            app("/Applications/Old.app", "com.example.old"),
            app("/Applications/Tools/Never.app", "com.example.never"),
        ]

        var files = StubFiles(sizes: sizes, files: Dictionary(uniqueKeysWithValues: plists))
        files.used = [
            URL(filePath: "/Applications/Xcode.app"): now.addingTimeInterval(-86_400),
            URL(filePath: "/Applications/Old.app"): now.addingTimeInterval(-150 * 86_400),
        ]

        return try await AppFindings(files: files, home: home, now: now).collect()
    }

    @Test func everyAppIsShownAndNeedsReview() async throws {
        let apps = try await findings()

        #expect(apps.map(\.title) == ["Xcode", "Old", "Never"])
        #expect(apps.allSatisfy { $0.safety == .review && $0.category == .apps })
    }

    @Test func onlyAppsUnusedForThreeMonthsCanBeFreed() async throws {
        let apps = try await findings()

        #expect(apps.map(\.reclaimable) == [nil, 800_000_000, 50_000_000])
        #expect(apps.map { $0.flags.contains(.unused) } == [false, true, true])
    }

    @Test func ownerIsTheAppItself() async throws {
        let xcode = try #require(try await findings().first)

        #expect(xcode.owner == .apps([Owner.App(name: "Xcode", bundleID: "com.apple.dt.Xcode")]))
        #expect(xcode.facts.first?.facts.first?.value == "1.0")
    }
}
