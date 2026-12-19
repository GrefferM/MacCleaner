import Core
import Foundation
import Testing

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
}
