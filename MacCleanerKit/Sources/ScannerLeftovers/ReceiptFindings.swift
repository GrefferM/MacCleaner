import Core
import Foundation
import Inventory

struct ReceiptFindings: Sendable {
    private static let receipts = URL(filePath: "/var/db/receipts")

    let files: any FileReading
    let home: URL

    func collect(_ receipts: [PackageReceipt]) async throws -> [Finding] {
        let installed = Set(AppBundles.all(files: files, home: home).map(\.lastPathComponent))
        let empty = receipts.filter { receipt in
            !receipt.leaves.contains(where: files.exists) && !hasMovedApp(receipt, installed: installed)
        }
        let paths = empty.map { receipt in
            ["plist", "bom"].map { Self.receipts.appending(path: "\(receipt.id).\($0)") }.filter(files.exists)
        }
        let sizes = try await files.sizes(of: paths.flatMap(\.self), skippingUnreadable: true)

        return zip(empty, paths).map { finding($0, paths: $1, sizes: sizes) }
    }

    private func hasMovedApp(_ receipt: PackageReceipt, installed: Set<String>) -> Bool {
        ([receipt.root] + receipt.paths).contains {
            $0.pathExtension == "app" && installed.contains($0.lastPathComponent)
        }
    }

    private func finding(_ receipt: PackageReceipt, paths: [URL], sizes: [URL: Int64]) -> Finding {
        let size = paths.compactMap { sizes[$0] }.reduce(0, +)
        let installed = receipt.installed?.formatted(date: .long, time: .omitted) ?? "—"

        return Finding(
            id: "leftovers.receipt.\(receipt.id)",
            scanner: .leftovers,
            group: String(localized: .leftoversReceiptsGroup),
            title: receipt.id,
            summary: String(localized: .leftoversReceiptSummary),
            subtitle: receipt.version,
            paths: paths,
            size: size > 0 ? size : nil,
            reclaimable: size > 0 ? size : nil,
            lastChange: receipt.installed,
            status: String(localized: .leftoversStatusNoFiles),
            facts: [
                FactSection(
                    .leftoversFactsOrigin,
                    [Fact(.leftoversFactVersion, receipt.version), Fact(.leftoversFactInstalled, installed)]
                ),
            ],
            evidence: [String(localized: .leftoversEvidenceNoFiles(count: receipt.leaves.count))],
            flags: [.ownerMissing],
            owner: .missingApp(receipt.id),
            proposal: SafetyProposal(.review, because: .leftoversReceiptSafety)
        )
    }
}
