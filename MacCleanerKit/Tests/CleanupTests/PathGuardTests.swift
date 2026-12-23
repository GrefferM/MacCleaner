@testable import Cleanup
import Core
import Foundation
import Testing
import TestSupport

struct PathGuardTests {
    private func obstacle(_ path: String, in home: URL) -> CleanupObstacle? {
        PathGuard(files: ReadOnlyFS(), home: home).obstacle(at: home.appending(path: path))
    }

    @Test func allowsItemsInsideKnownFolders() throws {
        let home = try TemporaryDirectory()

        for path in ["Library/Caches/tool", ".cache/tool", ".tool", ".local/share/tool", "Projects/app/node_modules"] {
            #expect(obstacle(path, in: home.url) == nil, "\(path)")
        }
    }

    @Test func refusesSharedFolders() throws {
        let home = try TemporaryDirectory()

        let shared = [
            "Library", "library/caches", "Library/Caches", "Documents", ".config", ".cache", ".local/share", ".ssh",
            ".ssh/id_ed25519", ".Trash/file", "Library/Keychains/login.keychain-db", "Library/Mobile Documents/a/b",
        ]

        for path in shared {
            #expect(obstacle(path, in: home.url) == .sharedFolder, "\(path)")
        }
    }

    @Test func allowsFileInHomeRoot() throws {
        let home = try TemporaryDirectory()

        try home.file("disk.iso", bytes: 1)

        #expect(obstacle("disk.iso", in: home.url) == nil)
    }

    @Test func refusesEverythingOutsideHome() throws {
        let home = try TemporaryDirectory()

        #expect(obstacle("", in: home.url) == .outsideHome)
        #expect(obstacle("../other/folder", in: home.url) == .outsideHome)
        #expect(obstacle("Projects/../../other", in: home.url) == .outsideHome)
        #expect(obstacle("Library/Caches/../../Documents", in: home.url) == .sharedFolder)
    }

    @Test func refusesPathsBehindLinks() throws {
        let home = try TemporaryDirectory()
        let outside = try TemporaryDirectory()

        try outside.file("data/file", bytes: 1)
        try home.file("Projects/real/file", bytes: 1)
        try home.link("Projects/away", to: outside.url)
        try home.link("Projects/alias", to: home.url.appending(path: "Projects/real"))

        #expect(obstacle("Projects/away/data", in: home.url) == .behindLink)
        #expect(obstacle("Projects/alias/file", in: home.url) == .behindLink)
        #expect(obstacle("Projects/away", in: home.url) == nil)
    }

    @Test func allowsOnlyWholeAppsInApplications() throws {
        let home = try TemporaryDirectory()
        let paths = PathGuard(files: ReadOnlyFS(), home: home.url)

        #expect(paths.obstacle(at: URL(filePath: "/Applications/Some.app")) == nil)

        for path in [
            "/Applications", "/Applications/Utilities", "/Applications/Some.app/Contents", "/System/Applications/A.app",
            "/Applications/Some.app/Inner.app", "/Library/A.app", "/Applications/a/b/C.app",
            "/Applications/../usr/A.app",
        ] {
            #expect(paths.obstacle(at: URL(filePath: path)) == .outsideHome, "\(path)")
        }
    }

    @Test func allowsAppFolderOnlyWithoutApps() throws {
        let home = try TemporaryDirectory()
        let app = try home.file("Applications/Kit/Kit.app/a", bytes: 1).deletingLastPathComponent()
        let folder = app.deletingLastPathComponent()
        let rule = AppFolder(files: ReadOnlyFS(), home: home.url)

        #expect(!rule.isLeftover(folder))
        #expect(rule.isLeftover(folder, after: app))

        try home.file("Applications/Kit/notes.txt", bytes: 1)

        #expect(!rule.isLeftover(folder, after: app))
        #expect(!rule.isLeftover(folder.deletingLastPathComponent(), after: app))
    }
}
