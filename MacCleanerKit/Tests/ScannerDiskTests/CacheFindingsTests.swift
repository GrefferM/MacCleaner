import Core
import Foundation
@testable import ScannerDisk
import Testing

struct CacheFindingsTests {
    private func findings() async throws -> [Finding] {
        try await CacheFindings(files: try SampleMac.files(), home: SampleMac.home).collect()
    }

    private func finding(_ title: String) async throws -> Finding {
        try #require(try await findings().first { $0.title == title })
    }

    @Test func toolCachesAreSafe() async throws {
        for title in ["projector", "uv", "pip", "node-gyp", "Stencilry", "gopls", "goimports", "SwiftLint"] {
            let cache = try await finding(title)

            #expect(cache.safety == .safe, "\(title)")
            #expect(cache.reclaimable == cache.size, "\(title)")
        }
    }

    @Test func folderOnlySimilarToToolNeedsReview() async throws {
        let homebrew = try await finding("Homebrew")

        #expect(homebrew.safety == .review)
        #expect(homebrew.owner == .tool("brew"))
        #expect(homebrew.facts.first?.facts.last?.value == "назва лише схожа на інструмент brew у /opt/homebrew/bin")
    }

    @Test func installedAppCachesNeedReview() async throws {
        let titles = [
            "Globex", "com.datum.compass", "com.aidalabs.aidadesktop", "Modelix", "Orbita", "setupkit",
            "Docker Desktop", "com.tinyworks.chattermac",
        ]

        for title in titles {
            #expect(try await finding(title).safety == .review, "\(title)")
        }
    }

    @Test func eachFolderIsItsOwnRow() async throws {
        let titles = try await findings().map(\.title)

        #expect(titles.contains("Globex"))
        #expect(titles.contains("surfer_crashpad_handler"))
        #expect(titles.contains("com.globex.weightless"))
        #expect(try await findings().allSatisfy { $0.children == nil })
    }

    @Test func ownerIsShownInFacts() async throws {
        let owner = try #require(try await finding("Globex").facts.first?.facts.first?.value)

        #expect(owner == "Globex Surfer")
        #expect(try await finding("uv").facts.first?.facts.first?.value == "uv, інструмент командного рядка")

        let leftover = try await finding("org.beacon.libbeacon").facts.first?.facts.first?.value

        #expect(leftover == "немає (очікувався org.beacon.libbeacon)")
    }

    @Test func ownerKindIsPassedToFinding() async throws {
        #expect(try await finding("uv").owner == .tool("uv"))
        let surfer = Owner.App(name: "Globex Surfer", bundleID: "com.globex.Surfer")

        #expect(try await finding("Globex").owner == .apps([surfer]))
        #expect(try await finding("com.globex.weightless").owner == .missingApp("com.globex.weightless"))
        #expect(try await finding("swiftbox").owner == .unknown)
        let jetbrains = try await finding("JetBrains").owner

        #expect(jetbrains.map { if case let .apps(apps) = $0 { apps.count } else { 0 } } == 3)
    }

    @Test func unknownOwnerIsExplained() async throws {
        let facts = try #require(try await finding("swiftbox").facts.first?.facts)

        #expect(facts.map(\.value) == [
            "не визначено", "назва не збігається з жодною встановленою програмою чи інструментом командного рядка",
        ])
    }

    @Test func vendorFolderBelongsToAllItsApps() async throws {
        let jetbrains = try await finding("JetBrains")
        let owner = try #require(jetbrains.facts.first?.facts.first?.value)

        #expect(jetbrains.safety == .review)
        #expect(owner == "CLion, PhpStorm, RubyMine")
    }

    @Test func cacheOfMissingAppIsLeftover() async throws {
        let weightless = try await finding("com.globex.weightless")

        #expect(weightless.safety == .review)
        #expect(weightless.flags == [.ownerMissing])
        #expect(try await finding("org.beacon.libbeacon").flags == [.ownerMissing])
    }

    @Test func unknownCachesNeedReview() async throws {
        let titles = [
            "swiftbox", "dotspace", "photon", "kolibri", "ms-stagehand-mcp", "photon-builder",
            "plainscript", "venvbox", "Surfium",
        ]

        for title in titles {
            let cache = try await finding(title)

            #expect(cache.safety == .review, "\(title)")
            #expect(cache.reclaimable == cache.size, "\(title)")
        }
    }

    @Test func macOSComponentCachesAreProtected() async throws {
        for title in ["askpermissiond", "GameKit", "softwareupdate", "PassKit", "GeoServices"] {
            let cache = try await finding(title)

            #expect(cache.safety == .protected, "\(title)")
            #expect(cache.owner == .macOS, "\(title)")
            #expect(cache.reclaimable == 0, "\(title)")
        }

        let facts = try #require(try await finding("softwareupdate").facts.first?.facts)

        #expect(facts.map(\.value) == ["macOS", "назва збігається з компонентом macOS /usr/sbin/softwareupdate"])
    }

    @Test func componentStartedByLaunchdIsFound() async throws {
        let match = try await finding("askpermissiond").facts.first?.facts.last?.value

        #expect(match?.hasSuffix("/AskPermission.framework/Versions/A/Resources/askpermissiond") == true)
    }

    @Test func cacheOfMacOSToolNeedsReview() async throws {
        let swiftpm = try await finding("org.swift.swiftpm")

        #expect(swiftpm.safety == .review)
        #expect(swiftpm.owner == .tool("swift"))
        #expect(swiftpm.flags.isEmpty)
        let facts = swiftpm.facts.first?.facts.map(\.value)

        #expect(facts == ["swift, інструмент macOS", "за інструментом macOS у /usr/bin"])
    }

    @Test func macOSToolMustBeWholePartOfName() async throws {
        let index = OwnerIndex(files: try SampleMac.files(), home: SampleMac.home)

        #expect(index.owner(of: "ARFileCache") == .unknown)
    }

    @Test func appleCachesAreProtected() async throws {
        let apple = try await findings().filter { $0.title.hasPrefix("com.apple.") }

        #expect(apple.count == 12)
        #expect(apple.allSatisfy { $0.safety == .protected && $0.owner == .macOS && $0.reclaimable == 0 })

        let facts = try await finding("com.apple.python").facts.first?.facts.map(\.value)

        #expect(facts == ["macOS", "ідентифікатор Apple (com.apple.…)"])
    }

    @Test func skipsEmptyFolders() async throws {
        #expect(try await !findings().map(\.title).contains("TrickPlay"))
    }

    @Test func allFindingsAreDiskCaches() async throws {
        #expect(try await findings().allSatisfy { $0.scanner == .disk && $0.category == .caches && $0.group == "Кеші" })
    }
}
