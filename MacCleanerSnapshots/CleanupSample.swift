import Cleanup
import Core
import Foundation

enum CleanupSample {
    static let findings: [Finding] = [
        finding("projector", ".cache/projector", 6_228_000_000, .safe),
        finding("org.swift.swiftpm", "Library/Caches/org.swift.swiftpm", 1_288_000_000, .safe),
        finding("DerivedData", "Library/Developer/Xcode/DerivedData", 627_100_000, .safe),
        finding("RubyMine", "Library/Caches/JetBrains/RubyMine2026.2", 10_740_000_000, .review, owner: "RubyMine"),
        finding("swiftbox", ".cache/swiftbox", 2_684_000_000, .review),
        finding("com.globex.weightless", "Library/Caches/com.globex.weightless", 433_000_000, .review),
    ]

    static let archives = finding("Архіви", "Library/Developer/Xcode/Archives", 1_220_000_000, .risky)

    static let refusals = [
        CleanupRefusal(
            findingID: "uv",
            title: "uv",
            url: url(".cache/uv"),
            size: 2_580_000_000,
            obstacle: .missing
        ),
        CleanupRefusal(
            findingID: "code",
            title: "code",
            url: URL(filePath: "/usr/local/bin/code"),
            size: nil,
            obstacle: .outsideHome
        ),
    ]

    static func plan(_ findings: [Finding], refusals: [CleanupRefusal] = []) -> CleanupPlan {
        CleanupPlan(items: findings.map(item), refusals: refusals)
    }

    static var history: [CleanupEntry] {
        let first = UUID()
        let second = UUID()
        let today = Date(timeIntervalSince1970: 1_797_927_240)
        let items = findings.map(item)
        let trashed = url(".Trash/sample")

        return [
            CleanupEntry(items[0], operation: first, date: today, trashed: trashed, state: .trashed),
            CleanupEntry(items[1], operation: first, date: today, state: .failed(.changed)),
            CleanupEntry(items[2], operation: first, date: today, trashed: trashed, state: .trashed),
            CleanupEntry(items[4], operation: first, date: today, state: .restored(today)),
            CleanupEntry(
                items[5],
                operation: second,
                date: today.addingTimeInterval(-160_000),
                trashed: trashed,
                state: .trashed
            ),
        ]
    }

    private static func item(_ finding: Finding) -> CleanupItem {
        CleanupItem(
            finding: finding,
            url: finding.paths[0],
            size: finding.size ?? 0,
            identity: FileIdentity(number: 1, created: .distantPast, kind: "NSFileTypeDirectory")
        )
    }

    private static func finding(
        _ title: String,
        _ path: String,
        _ size: Int64,
        _ safety: Safety,
        owner: String? = nil
    ) -> Finding {
        Finding(
            id: title,
            scanner: .disk,
            group: title,
            title: title,
            summary: title,
            category: .caches,
            paths: [url(path)],
            size: size,
            reclaimable: size,
            owner: owner.map { .apps([Owner.App(name: $0, bundleID: $0)]) },
            removal: .trash,
            proposal: SafetyProposal(safety, because: "Власника не знайдено, але папка лежить серед кешів.")
        )
    }

    private static func url(_ path: String) -> URL {
        URL.homeDirectory.appending(path: path)
    }
}
