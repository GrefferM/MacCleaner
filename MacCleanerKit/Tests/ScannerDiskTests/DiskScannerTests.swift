import Core
import Foundation
@testable import ScannerDisk
import Testing
import TestSupport

struct DiskScannerTests {
    @Test func reportsCoverageForEveryCountedCategory() async throws {
        let scanner = DiskScanner(files: StubFiles(), runner: StubRunner(), home: URL(filePath: "/Users/test"))
        var coverage: [DiskCategory: CoverageState] = [:]

        for try await event in scanner.scan() {
            if case let .coverage(item) = event {
                coverage[item.category] = item.state
            }
        }

        #expect(coverage[.docker] == .skipped("Команду docker не знайдено"))
        #expect(coverage[.models] == nil)
        let checked = DiskCategory.allCases.filter { coverage[$0] == .checked }

        #expect(checked == [.apps, .caches, .node, .ide, .agents, .xcode, .other])
    }
}
