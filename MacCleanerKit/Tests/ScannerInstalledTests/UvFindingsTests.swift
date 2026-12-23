import Core
import Foundation
@testable import ScannerInstalled
import Testing
import TestSupport

struct UvFindingsTests {
    private static let home = URL(filePath: "/Users/developer")
    private static let python = home.appending(path: ".local/share/uv/python/cpython-3.12.16-macos-aarch64-none")

    @Test func uvPythonIsOneRow() async throws {
        let files = StubFiles(sizes: [Self.python: 74_000_000, Self.python.appending(path: "bin/python3.12"): 1])
        let python = try #require(try await UvFindings(files: files, home: Self.home).collect().first)

        #expect(python.title == "Python 3.12.16")
        #expect(python.source == .uvInstall)
        #expect(python.size == 74_000_000)
        #expect(python.safety == .review)
    }
}
