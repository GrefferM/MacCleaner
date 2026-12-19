import Core
import Foundation
@testable import ScannerDisk
import Testing

struct CacheFindingsTests {
    private func findings() throws -> [Finding] {
        try CacheFindings(files: try SampleMac.files(), home: SampleMac.home).collect()
    }

    private func finding(_ title: String) throws -> Finding {
        try #require(try findings().first { $0.title == title })
    }

    @Test func toolCachesAreSafe() throws {
        for title in ["projector", "uv", "pip", "node-gyp", "Stencilry", "gopls", "goimports", "SwiftLint"] {
            let cache = try finding(title)

            #expect(cache.safety == .safe, "\(title)")
            #expect(cache.reclaimable == cache.size, "\(title)")
        }
    }

    @Test func folderOnlySimilarToToolNeedsReview() throws {
        let homebrew = try finding("Homebrew")

        #expect(homebrew.safety == .review)
        #expect(homebrew.owner == .tool("brew"))
        #expect(homebrew.facts.first?.facts.last?.value == "назва лише схожа на інструмент brew у /opt/homebrew/bin")
    }

    @Test func installedAppCachesNeedReview() throws {
        let titles = [
            "Globex", "com.datum.compass", "com.aidalabs.aidadesktop", "Modelix", "Orbita", "setupkit",
            "Docker Desktop", "com.tinyworks.chattermac",
        ]

        for title in titles {
            #expect(try finding(title).safety == .review, "\(title)")
        }
    }

    @Test func eachFolderIsItsOwnRow() throws {
        let titles = try findings().map(\.title)

        #expect(titles.contains("Globex"))
        #expect(titles.contains("surfer_crashpad_handler"))
        #expect(titles.contains("com.globex.weightless"))
        #expect(try findings().allSatisfy { $0.children == nil })
    }

    @Test func ownerIsShownInFacts() throws {
        let owner = try #require(try finding("Globex").facts.first?.facts.first?.value)

        #expect(owner == "Globex Surfer")
        #expect(try finding("uv").facts.first?.facts.first?.value == "uv, інструмент командного рядка")

        let leftover = try finding("org.beacon.libbeacon").facts.first?.facts.first?.value

        #expect(leftover == "немає (очікувався org.beacon.libbeacon)")
    }

    @Test func ownerKindIsPassedToFinding() throws {
        #expect(try finding("uv").owner == .tool("uv"))
        #expect(try finding("Globex").owner == .apps([Owner.App(name: "Globex Surfer", bundleID: "com.globex.Surfer")]))
        #expect(try finding("com.globex.weightless").owner == .missingApp("com.globex.weightless"))
        #expect(try finding("swiftbox").owner == .unknown)
        #expect(try finding("JetBrains").owner.map { if case let .apps(apps) = $0 { apps.count } else { 0 } } == 3)
    }

    @Test func unknownOwnerIsExplained() throws {
        let facts = try #require(try finding("swiftbox").facts.first?.facts)

        #expect(facts.map(\.value) == [
            "не визначено", "назва не збігається з жодною встановленою програмою чи інструментом командного рядка",
        ])
    }

    @Test func vendorFolderBelongsToAllItsApps() throws {
        let jetbrains = try finding("JetBrains")
        let owner = try #require(jetbrains.facts.first?.facts.first?.value)

        #expect(jetbrains.safety == .review)
        #expect(owner == "CLion, PhpStorm, RubyMine")
    }

    @Test func cacheOfMissingAppIsLeftover() throws {
        let weightless = try finding("com.globex.weightless")

        #expect(weightless.safety == .review)
        #expect(weightless.flags == [.ownerMissing])
        #expect(try finding("org.beacon.libbeacon").flags == [.ownerMissing])
    }

    @Test func unknownCachesNeedReview() throws {
        let titles = [
            "swiftbox", "dotspace", "photon", "kolibri", "ms-stagehand-mcp", "photon-builder",
            "GeoServices", "plainscript", "venvbox", "Surfium",
        ]

        for title in titles {
            let cache = try finding(title)

            #expect(cache.safety == .review, "\(title)")
            #expect(cache.reclaimable == cache.size, "\(title)")
        }
    }

    @Test func skipsAppleCachesAndEmptyFolders() throws {
        let titles = try findings().flatMap { [$0] + ($0.children ?? []) }.map(\.title)

        #expect(!titles.contains { $0.hasPrefix("com.apple.") })
        #expect(!titles.contains("TrickPlay"))
    }

    @Test func allFindingsAreDiskCaches() throws {
        #expect(try findings().allSatisfy { $0.scanner == .disk && $0.category == .caches && $0.group == "Кеші" })
    }
}
