import Core
import Foundation
import Testing

struct FullDiskAccessTests {
    private let home = URL(filePath: "/Users/test")
    private var safari: URL { home.appending(path: "Library/Safari") }
    private var mail: URL { home.appending(path: "Library/Mail") }

    @Test func grantedWhenExistingFolderIsListable() {
        let files = StubFiles(existing: [safari], listable: [safari])

        #expect(FullDiskAccess(files: files, home: home).isGranted)
    }

    @Test func deniedWhenExistingFolderIsClosed() {
        let files = StubFiles(existing: [safari, mail], listable: [])

        #expect(!FullDiskAccess(files: files, home: home).isGranted)
    }

    @Test func grantedWhenAnyExistingFolderIsListable() {
        let files = StubFiles(existing: [safari, mail], listable: [mail])

        #expect(FullDiskAccess(files: files, home: home).isGranted)
    }

    @Test func deniedWhenNoProtectedFolderExists() {
        #expect(!FullDiskAccess(files: StubFiles(), home: home).isGranted)
    }
}
