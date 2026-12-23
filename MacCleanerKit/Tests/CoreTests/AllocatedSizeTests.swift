import Core
import Foundation
import Testing
import TestSupport

struct AllocatedSizeTests {
    private let files = ReadOnlyFS()

    @Test func fileTakesAtLeastItsLength() throws {
        let directory = try TemporaryDirectory()
        let file = try directory.file("a.bin", bytes: 10_000)

        #expect(try files.allocatedSize(of: file).bytes >= 10_000)
    }

    @Test func directorySumsNestedFiles() throws {
        let directory = try TemporaryDirectory()
        let first = try directory.file("a.bin", bytes: 10_000)
        let second = try directory.file("nested/deeper/b.bin", bytes: 50_000)
        let expected = try files.allocatedSize(of: first).bytes + files.allocatedSize(of: second).bytes

        #expect(try files.allocatedSize(of: directory.url).bytes == expected)
    }

    @Test func emptyDirectoryIsZero() throws {
        let directory = try TemporaryDirectory()

        #expect(try files.allocatedSize(of: directory.url).bytes == 0)
    }

    @Test func missingPathThrows() {
        #expect(throws: (any Error).self) {
            try files.allocatedSize(of: URL(filePath: "/nonexistent-\(UUID().uuidString)"))
        }
    }
}
