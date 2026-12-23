import Core
import Foundation
@testable import ScannerLeftovers
import Testing
import TestSupport

struct DuplicateAppFindingsTests {
    private static let home = URL(filePath: "/Users/developer")

    private func plist(_ version: String) throws -> Data {
        let info = ["CFBundleIdentifier": "org.opennet.client.app", "CFBundleShortVersionString": version]

        return try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
    }

    @Test func olderCopyOfSameAppIsDuplicate() async throws {
        let new = URL(filePath: "/Applications/OpenNet Connect/OpenNet Connect.app")
        let old = URL(filePath: "/Applications/OpenNet Connect.app")
        let link = URL(filePath: "/Applications/Old Link.app")

        var files = StubFiles(
            sizes: [new: 300_000_000, old: 280_000_000],
            files: [
                new.appending(path: "Contents/Info.plist"): try plist("3.8.2"),
                old.appending(path: "Contents/Info.plist"): try plist("3.4.0"),
                link.appending(path: "Contents/Info.plist"): try plist("3.8.2"),
            ]
        )
        files.links = [link.path(percentEncoded: false): new]

        let findings = try await DuplicateAppFindings(files: files, home: Self.home).collect()

        #expect(findings.map(\.paths) == [[old]])
        #expect(findings.first?.reclaimable == 280_000_000)
        #expect(findings.first?.evidence.first?.contains("3.8.2") == true)
    }
}
