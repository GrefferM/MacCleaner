import Cleanup
import Core
import Foundation
import Testing
import TestSupport

struct SystemTrashTests {
    @Test func roundTripKeepsContentsAndIdentity() throws {
        let files = ReadOnlyFS()
        let directory = try TemporaryDirectory()
        let file = try directory.file("MacCleanerKitTests-round-trip/a", bytes: 10)
        let folder = file.deletingLastPathComponent()
        let identity = files.identity(of: folder)
        let trashed = try #require(try SystemTrash().trash(folder))

        #expect(files.identity(of: folder) == nil)
        #expect(files.identity(of: trashed) == identity)

        try SystemTrash().restore(trashed, to: folder)

        #expect(files.identity(of: folder) == identity)
        #expect(files.identity(of: trashed) == nil)
        #expect(try files.data(at: file).count == 10)
    }

    @Test func movesDeadLinkAndBringsItBack() throws {
        let home = try TemporaryDirectory()
        let target = home.url.appending(path: "Tool.app/Contents/part.app")
        let link = try home.link("Part \(UUID().uuidString).app", to: target)
        let files = ReadOnlyFS()
        let trashed = try #require(try SystemTrash().trash(link))

        #expect(files.identity(of: link) == nil)
        #expect(files.linkDestination(trashed)?.path == target.path)

        try SystemTrash().restore(trashed, to: link)

        #expect(files.linkDestination(link)?.path == target.path)
    }
}
