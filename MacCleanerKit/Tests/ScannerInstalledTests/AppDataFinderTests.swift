import Core
import Foundation
@testable import ScannerInstalled
import Testing
import TestSupport

struct AppDataFinderTests {
    private static let home = URL(filePath: "/Users/developer")

    private static let apps = [
        "Globex Surfer": ("com.globex.Surfer", "Surfer"),
        "Globex Surfer Canary": ("com.globex.Surfer.canary", "Surfer Canary"),
        "Vector Studio Code": ("com.contoso.VSPad", "Code"),
        "RubyMine": ("com.jetbrains.RubyMine", "RubyMine"),
        "CLion": ("com.jetbrains.clion", "CLion"),
        "Chatter": ("com.tinyworks.chattermac", "Chatter"),
        "Notes One": ("com.one.notes", "Notes"),
        "Notes Two": ("com.two.notes", "Notes"),
        "Orbita/Orbita": ("org.orbita.orbita", "Orbita"),
    ]

    private static let library = [
        "Application Support/Globex/Surfer/Default", "Application Support/Globex/Surfer Canary/Default",
        "Application Support/Globex/DriveFS/x", "Application Support/Code/User", "Caches/com.contoso.VSPad/a",
        "Caches/com.contoso.VSPad.ShipIt/a", "Caches/com.contoso.VSPadInsiders/a", "Caches/com.globex.Surfer/a",
        "Caches/com.globex.Surfer.canary/a", "Application Support/JetBrains/RubyMine2026.3/a",
        "Application Support/JetBrains/CLion2026.2/a", "Application Support/JetBrains/Toolbox/a",
        "Application Support/Chatter/a", "Preferences/com.tinyworks.chattermac.plist",
        "Group Containers/R6S7T8U9V0.com.tinyworks.chattermac/a", "Group Containers/R6S7T8U9V0.chatter/a",
        "Containers/com.tinyworks.chattermac/a",
        "LaunchAgents/com.tinyworks.chattermac.plist",
        "LaunchAgents/com.globex.keystone.agent.plist", "Application Support/Notes/a",
        "Application Support/Chatterware/a",
    ]

    private func found() async throws -> [String: [AttachedItem]] {
        var data: [URL: Data] = [:]
        var sizes: [URL: Int64] = [:]
        var urls: [URL] = []

        for (path, app) in Self.apps {
            let url = URL(filePath: "/Applications/\(path).app")

            urls.append(url)
            data[url.appending(path: "Contents/Info.plist")] = try PropertyListSerialization.data(
                fromPropertyList: ["CFBundleIdentifier": app.0, "CFBundleName": app.1],
                format: .xml,
                options: 0
            )
        }

        for path in Self.library {
            let url = Self.home.appending(path: "Library/\(path)")

            data[url] = Data()
            sizes[url.pathExtension == "plist" ? url : url.deletingLastPathComponent()] = 1
        }

        let link = URL(filePath: "/Applications/Orbita/Plan Editor.app")
        let command = Self.home.appending(path: ".local/bin/orbita-cli")

        data[link] = Data()
        data[command] = Data()

        var files = StubFiles(sizes: sizes, files: data)
        files.links = [
            "/Applications/Orbita/Plan Editor.app": URL(filePath: "/Applications/Orbita/Orbita.app/Contents/Plan.app"),
            command.path(percentEncoded: false): URL(filePath: "/Applications/Orbita/Orbita.app/Contents/orbita-cli"),
        ]

        let result = try await AppDataFinder(files: files, home: Self.home).collect(for: urls)

        return Dictionary(uniqueKeysWithValues: result.map { (AppBundles.name(of: $0.key), $0.value) })
    }

    private func paths(_ name: String) async throws -> Set<String> {
        let root = Self.home.appending(path: "Library").components.count

        return Set(try await found()[name, default: []].map { attachment in
            attachment.url.components.dropFirst(root).joined(separator: "/")
        })
    }

    @Test func findsDataByIdentifierNameAndVendor() async throws {
        #expect(try await paths("Chatter") == [
            "Application Support/Chatter", "Preferences/com.tinyworks.chattermac.plist",
            "Group Containers/R6S7T8U9V0.com.tinyworks.chattermac", "Containers/com.tinyworks.chattermac",
            "LaunchAgents/com.tinyworks.chattermac.plist",
        ])

        #expect(try await paths("Vector Studio Code") == [
            "Application Support/Code", "Caches/com.contoso.VSPad", "Caches/com.contoso.VSPad.ShipIt",
        ])

        #expect(try await paths("RubyMine") == ["Application Support/JetBrains/RubyMine2026.3"])
    }

    @Test func leavesDataOfOtherApps() async throws {
        #expect(try await paths("Globex Surfer") == ["Application Support/Globex/Surfer", "Caches/com.globex.Surfer"])

        #expect(try await paths("Globex Surfer Canary") == [
            "Application Support/Globex/Surfer Canary", "Caches/com.globex.Surfer.canary",
        ])

        #expect(try await paths("Notes One").isEmpty)
        #expect(try await paths("Notes Two").isEmpty)
    }

    @Test func linksIntoAppGoWithIt() async throws {
        let links = try #require(try await found()["Orbita"])

        #expect(Set(links.map(\.url.lastPathComponent)) == ["Plan Editor.app", "orbita-cli", "Orbita"])
        #expect(links.allSatisfy { $0.safety == .safe })
    }

    @Test func onlyRebuiltDataIsSafe() async throws {
        let code = try #require(try await found()["Vector Studio Code"])

        #expect(code.filter { $0.safety == .safe }.allSatisfy { $0.place == "Caches" })
        #expect(code.first { $0.place == "Application Support" }?.safety == .review)
    }
}
