import Core
import Foundation
@testable import ScannerDisk
import Testing
import TestSupport

struct IDEFindingsTests {
    private static let home = URL(filePath: "/Users/developer")

    private func files(withApps: Bool = true) throws -> StubFiles {
        let text = try #require(String(bytes: try Bundle.module.fixture("jetbrains", "txt"), encoding: .utf8))
        var section = ""
        var sizes: [URL: Int64] = [:]
        var files: [URL: Data] = [:]

        for line in text.split(separator: "\n").map(String.init) {
            if line.hasPrefix("== ") {
                section = String(line.dropFirst(3))
            } else if section == "apps" {
                guard withApps else { continue }

                let columns = line.components(separatedBy: " | ")
                let app = URL(filePath: columns[0])
                let name = app.deletingPathExtension().lastPathComponent
                let info = ["dataDirectoryName": columns[1], "version": columns[2]]
                let plist = ["CFBundleIdentifier": "com.jetbrains.\(name.lowercased())"]

                files[app.appending(path: "Contents/Resources/product-info.json")] = try JSONSerialization.data(
                    withJSONObject: info
                )
                files[app.appending(path: "Contents/Info.plist")] = try PropertyListSerialization.data(
                    fromPropertyList: plist,
                    format: .xml,
                    options: 0
                )
            } else {
                let columns = line.split(separator: "\t", maxSplits: 1).map(String.init)

                sizes[URL(filePath: columns[1])] = (Int64(columns[0]) ?? 0) * 1_024
            }
        }

        return StubFiles(sizes: sizes, files: files)
    }

    private func findings(withApps: Bool = true) async throws -> [Finding] {
        try await IDEFindings(files: try files(withApps: withApps), home: Self.home).collect()
    }

    private func finding(_ title: String, withApps: Bool = true) async throws -> Finding {
        try #require(try await findings(withApps: withApps).first { $0.title == title })
    }

    @Test func eachVersionIsItsOwnRow() async throws {
        let titles = try await findings().map(\.title)

        #expect(titles == ["CLion 2026.2", "PhpStorm 2026.2", "RubyMine 2026.2", "RubyMine 2026.3"])
        #expect(try await findings().allSatisfy { $0.category == .ide && $0.group == "JetBrains" })
    }

    @Test func oldVersionCanBeCleared() async throws {
        let old = try await finding("RubyMine 2026.2")
        let parts = try #require(old.children)

        #expect(old.subtitle == "стара версія, встановлено 2026.3")
        #expect(parts.map(\.title) == ["Кеші й індекси", "Налаштування й плагіни", "Логи"])
        #expect(parts.map(\.safety) == [.safe, .review, .safe])
        #expect(old.reclaimable == old.size)
        #expect(old.flags.isEmpty)
    }

    @Test func currentVersionKeepsSettings() async throws {
        let current = try await finding("RubyMine 2026.3")
        let parts = try #require(current.children)

        #expect(current.subtitle == "встановлена версія")
        #expect(parts.map(\.safety) == [.review, .protected, .safe])
        #expect(parts[1].reclaimable == 0)
        #expect(current.owner == .apps([Owner.App(name: "RubyMine", bundleID: "com.jetbrains.rubymine")]))
    }

    @Test func removedIdeIsLeftover() async throws {
        let clion = try await finding("CLion 2026.2", withApps: false)

        #expect(clion.subtitle == "програму видалено")
        #expect(clion.flags == [.ownerMissing])
        #expect(clion.children?.map(\.safety) == [.safe, .review, .safe])
    }

    @Test func jetBrainsCacheFolderIsNotCountedTwice() async throws {
        let claimed = [SampleMac.home.appending(path: "Library/Caches/JetBrains/RubyMine2026.2")]
        let files = try SampleMac.files()
        let caches = try await CacheFindings(files: files, home: SampleMac.home, claimed: claimed).collect()

        #expect(!caches.contains { $0.title == "JetBrains" })
    }
}
