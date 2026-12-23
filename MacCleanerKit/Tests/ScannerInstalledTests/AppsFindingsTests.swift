import Core
import Foundation
@testable import ScannerInstalled
import Testing
import TestSupport

struct AppsFindingsTests {
    private static let home = URL(filePath: "/Users/developer")
    private static let now = Date(timeIntervalSince1970: 1_797_724_800)

    private static let apps = [
        "/Applications/Xcode.app": "com.apple.dt.Xcode",
        "/Applications/Safari.app": "com.apple.Safari",
        "/Applications/Postcard.app": "com.postcards.Postcard",
        "/Applications/OpenDesk.app": "org.opendesk.script",
    ]

    private func findings() async throws -> [Finding] {
        var files: [URL: Data] = [:]
        var sizes: [URL: Int64] = [:]

        for (path, id) in Self.apps {
            let url = URL(filePath: path)

            sizes[url] = 100_000_000
            files[url.appending(path: "Contents/Info.plist")] = try PropertyListSerialization.data(
                fromPropertyList: ["CFBundleIdentifier": id, "CFBundleShortVersionString": "1.0"],
                format: .xml,
                options: 0
            )
        }

        files[URL(filePath: "/Applications/Xcode.app/Contents/_MASReceipt/receipt")] = Data()

        sizes[URL(filePath: "/Applications/Orbita/LayerView.app")] = 1
        var stub = StubFiles(sizes: sizes, files: files)
        let inside = URL(filePath: "/Applications/Orbita/Orbita.app/Contents/Applications/LayerView.app")

        stub.links = ["/Applications/Orbita/LayerView.app": inside]
        stub.used = [
            URL(filePath: "/Applications/Xcode.app"): Self.now.addingTimeInterval(-86_400),
            URL(filePath: "/Applications/Postcard.app"): Self.now.addingTimeInterval(-200 * 86_400),
        ]

        let known: Set<[String]> = [URL(filePath: "/Applications/OpenDesk.app").components]

        return try await AppsFindings(files: stub, home: Self.home, now: Self.now).collect(skipping: known)
    }

    private func finding(_ title: String) async throws -> Finding {
        try #require(try await findings().first { $0.title == title })
    }

    @Test func appsFromOtherSourcesAreSkipped() async throws {
        #expect(Set(try await findings().map(\.title)) == ["Xcode", "Safari", "Postcard"])
    }

    @Test func appStoreAndAppleAppsAreRecognized() async throws {
        let xcode = try await finding("Xcode")
        let safari = try await finding("Safari")

        #expect(xcode.source == .appStore)
        #expect(xcode.flags.isEmpty)
        #expect(safari.source == .system)
        #expect(safari.safety == .protected)
        #expect(safari.flags.isEmpty)
    }

    @Test func draggedAppNotOpenedForMonthsIsUnused() async throws {
        let postcard = try await finding("Postcard")

        #expect(postcard.source == .appBundle)
        #expect(postcard.flags == [.unused])
        #expect(postcard.reclaimable == 100_000_000)
    }
}
