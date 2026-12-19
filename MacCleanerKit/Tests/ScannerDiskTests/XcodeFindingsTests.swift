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

    private func findings() async throws -> [Finding] {
        try await XcodeFindings(files: StubFiles(home: home, sizes: sampleMac), home: home).collect()
    }

    @Test func showsDerivedDataAndSimulators() async throws {
        let result = try await findings()

        #expect(result.map(\.title) == ["DerivedData", "Симулятори"])
        #expect(result.map(\.safety) == [.safe, .review])
        #expect(result.map(\.reclaimable) == [627_000_000, 9_019_000_000])
        #expect(result.allSatisfy { $0.scanner == .disk && $0.category == .xcode && $0.group == "Xcode" })
        #expect(result.allSatisfy { $0.owner == .apps([Owner.App(name: "Xcode", bundleID: "com.apple.dt.Xcode")]) })
    }

    private func simulatorFiles() throws -> StubFiles {
        let devices = home.appending(path: "Library/Developer/CoreSimulator/Devices")
        let text = try #require(String(bytes: try Fixture.data("simulators", "txt"), encoding: .utf8))
        let rows = text.split(separator: "\n").prefix { !$0.hasPrefix("==") }.map { $0.split(separator: "\t") }

        var sizes: [URL: Int64] = [:]
        var plists: [URL: Data] = [:]

        for row in rows {
            let device = devices.appending(path: String(row[1]))
            let info: [String: Any] = ["name": String(row[2]), "runtime": String(row[3]), "isDeleted": false]

            sizes[device] = (Int64(row[0]) ?? 0) * 1_024
            plists[device.appending(path: "device.plist")] = try PropertyListSerialization.data(
                fromPropertyList: info,
                format: .xml,
                options: 0
            )
        }

        sizes[devices] = sizes.values.reduce(0, +)

        return StubFiles(sizes: sizes, files: plists)
    }

    @Test func simulatorsAreSplitByDevice() async throws {
        let result = try await XcodeFindings(files: try simulatorFiles(), home: home).collect()
        let simulators = try #require(result.first { $0.title == "Симулятори" })
        let devices = try #require(simulators.children)
        let top = try #require(devices.first)

        #expect(devices.count == 6)
        #expect(top.title == "iPhone 17 Pro")
        #expect(top.subtitle == "iOS 26.4")
        #expect(top.size == Int64(2_100_000) * 1_024)
        #expect(devices[1].title == "iPhone 17")
        #expect(devices[1].subtitle == "iOS 27.3")
        #expect(devices.allSatisfy { $0.safety == .review && $0.reclaimable == $0.size })
        #expect(simulators.reclaimable == devices.reduce(0) { $0 + ($1.reclaimable ?? 0) })
        #expect(top.facts.first?.facts.map(\.value) == ["Xcode, CoreSimulator", "iOS 26.4"])
    }

    @Test func runtimeBecomesReadableSystem() {
        #expect(SimulatorDevices.system("com.apple.CoreSimulator.SimRuntime.iOS-27-3") == "iOS 27.3")
        #expect(SimulatorDevices.system("com.apple.CoreSimulator.SimRuntime.watchOS-12-0") == "watchOS 12.0")
    }

    @Test func missingFoldersGiveNothing() async throws {
        let xcode = XcodeFindings(files: StubFiles(), home: home)

        #expect(try await xcode.collect().isEmpty)
    }
}
