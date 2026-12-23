import Core
import Foundation
@testable import Inventory
@testable import ScannerLeftovers
import Testing
import TestSupport

struct ReceiptFindingsTests {
    private static let home = URL(filePath: "/Users/developer")

    private func receipt(_ id: String, root: String, paths: [String]) -> PackageReceipt {
        PackageReceipt(
            id: id,
            version: "1.0",
            installed: nil,
            root: URL(filePath: root),
            paths: paths.map { URL(filePath: root).appending(path: $0) }
        )
    }

    @Test func receiptWithoutFilesIsLeftover() async throws {
        let files = StubFiles(sizes: [
            URL(filePath: "/usr/local/bin/node"): 1,
            URL(filePath: "/Applications/OpenNet Connect/OpenNet Connect.app"): 1,
            URL(filePath: "/var/db/receipts/com.old.tool.bom"): 9_000,
            URL(filePath: "/var/db/receipts/com.old.tool.plist"): 1_000,
        ])
        let receipts = [
            receipt("org.nodejs.node.pkg", root: "/", paths: ["usr/local/bin/node"]),
            receipt("org.opennet.client.pkg", root: "/Applications/VPN/tmp/OpenNet Connect.app", paths: ["Contents"]),
            receipt("com.old.tool", root: "/", paths: ["usr/local/bin/old"]),
        ]

        let findings = try await ReceiptFindings(files: files, home: Self.home).collect(receipts)

        #expect(findings.map(\.title) == ["com.old.tool"])
        #expect(findings.first?.size == 10_000)
        #expect(findings.first?.safety == .review)
    }
}
