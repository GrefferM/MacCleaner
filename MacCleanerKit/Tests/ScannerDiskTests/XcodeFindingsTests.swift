import Core
import Foundation
@testable import ScannerDisk
import Testing

struct XcodeFindingsTests {
    private let home = URL(filePath: "/Users/test")

    private var sampleMac: [String: Int64] {
        [
            "Library/Developer/Xcode/DerivedData": 627_000_000,
            "Library/Developer/CoreSimulator/Devices": 9_019_000_000,
            "Library/Developer/CoreSimulator/Caches": 4_096,
        ]
    }

    private func findings() throws -> [Finding] {
        try XcodeFindings(files: StubFiles(home: home, sizes: sampleMac), home: home).collect()
    }

    @Test func showsDerivedDataAndSimulators() throws {
        let result = try findings()

        #expect(result.map(\.title) == ["DerivedData", "Симулятори"])
        #expect(result.map(\.safety) == [.safe, .review])
        #expect(result.map(\.reclaimable) == [627_000_000, 9_019_000_000])
        #expect(result.allSatisfy { $0.scanner == .disk && $0.category == .xcode && $0.group == "Xcode" })
        #expect(result.allSatisfy { $0.owner == .apps([Owner.App(name: "Xcode", bundleID: "com.apple.dt.Xcode")]) })
    }

    @Test func missingFoldersGiveNothing() throws {
        let xcode = XcodeFindings(files: StubFiles(), home: home)

        #expect(try xcode.collect().isEmpty)
    }
}
