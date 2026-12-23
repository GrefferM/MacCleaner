import Core
import Foundation
import Testing
import TestSupport

struct DirectorySearchTests {
    private let files = ReadOnlyFS()

    @Test func findsTopLevelMatchesOutsideHiddenExcludedAndPackages() throws {
        let directory = try TemporaryDirectory()

        try directory.file("shop/node_modules/a/node_modules/b/index.js", bytes: 10)
        try directory.file("work/api/node_modules/c/index.js", bytes: 10)
        try directory.file(".hidden/node_modules/d/index.js", bytes: 10)
        try directory.file("Library/node_modules/e/index.js", bytes: 10)
        try directory.file("Tool.app/Contents/node_modules/f/index.js", bytes: 10)

        let root = directory.url.standardizedFileURL.pathComponents

        let found = try files.directories(
            named: "node_modules",
            in: directory.url,
            excluding: [directory.url.appending(path: "Library")]
        )

        let relative = found.map { $0.standardizedFileURL.pathComponents.dropFirst(root.count).joined(separator: "/") }

        #expect(Set(relative) == ["shop/node_modules", "work/api/node_modules"])
    }

    @Test func largeItemsSkipSmallHiddenExcludedAndNamedFolders() throws {
        let directory = try TemporaryDirectory()

        try directory.file("Downloads/big.iso", bytes: 2_000_000)
        try directory.file("Downloads/small.txt", bytes: 10)
        try directory.file("Archive.bundle/part.bin", bytes: 2_000_000)
        try directory.file(".hidden/big.bin", bytes: 2_000_000)
        try directory.file("Library/big.bin", bytes: 2_000_000)
        try directory.file("shop/node_modules/big.bin", bytes: 2_000_000)

        let root = directory.url.standardizedFileURL.pathComponents

        let found = try files.largeItems(
            in: directory.url,
            atLeast: 1_000_000,
            excluding: [directory.url.appending(path: "Library")],
            skipping: ["node_modules"]
        )

        let relative = found.map { $0.url.components.dropFirst(root.count).joined(separator: "/") }

        #expect(Set(relative) == ["Downloads/big.iso", "Archive.bundle"])
        #expect(found.allSatisfy { $0.size >= 1_000_000 && $0.modified != nil })
    }
}
