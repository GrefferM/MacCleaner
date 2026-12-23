import Foundation
@testable import ScannerLeftovers
import Testing
import TestSupport

struct KnownNamesTests {
    private static let home = URL(filePath: "/Users/developer")

    private func names(identifier: String?) throws -> KnownNames {
        let app = URL(filePath: "/Applications/Probe Suite.app/Contents")
        let plist = try identifier.map {
            try PropertyListSerialization.data(
                fromPropertyList: ["CFBundleIdentifier": $0],
                format: .xml,
                options: 0
            )
        }

        return KnownNames(
            files: StubFiles(
                sizes: [app.appending(path: "MacOS/run"): 1],
                files: plist.map { [app.appending(path: "Info.plist"): $0] } ?? [:]
            ),
            home: Self.home
        )
    }

    @Test(arguments: [nil, "", "."])
    func appWithoutIdentifierIsKnownByName(identifier: String?) throws {
        let names = try names(identifier: identifier)

        #expect(names.owns(".ProbeSuite"))
        #expect(!names.owns(".kit"))
    }
}
