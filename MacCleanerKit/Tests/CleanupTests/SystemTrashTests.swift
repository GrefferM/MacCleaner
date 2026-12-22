import Cleanup
import Core
import Foundation
import Testing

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
}
