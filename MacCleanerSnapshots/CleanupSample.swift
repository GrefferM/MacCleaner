import Cleanup
import Core
import Foundation
@testable import MacCleaner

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

    static let docker = [
        command("Кеш збірки", 2_100_000_000, .safe, .dockerBuildCache),
        command("Образи", 3_200_000_000, .review, .dockerImages),
    ]

    static let simulators = [
        command("iPhone 17 Pro", 3_150_000_000, .review, .simulatorContents(UUID())),
        command("iOS 26.4 для симуляторів", 8_490_000_000, .review, .simulatorRuntime([UUID(), UUID()])),
    ]

    static let app = Finding(
        id: "Courier",
        scanner: .installed,
        group: "Програми",
        title: "Courier",
        summary: "Courier",
        category: .apps,
        paths: [URL(filePath: "/Applications/Courier.app")],
        size: 499_700_000,
        owner: .apps([Owner.App(name: "Courier", bundleID: "com.courierlabs.mac")]),
        removal: .trash,
        attachments: [
            data("Application Support/Courier", 312_000_000, .review),
            data("Caches/com.courierlabs.mac", 84_000_000, .safe),
            data("Preferences/com.courierlabs.mac.plist", 4_096, .review),
        ],
        proposal: SafetyProposal(.review, because: "У Кошик іде разом зі своїми даними.")
    )

    static var appPlan: CleanupPlan {
        let main = item(app)

        let attached = app.attachments.map { attachment in
            CleanupItem(
                finding: app,
                attachment: attachment,
                target: .file(attachment.url, identity),
                size: attachment.size,
                requires: main.id
            )
        }

        return CleanupPlan(items: [main] + attached, refusals: [])
    }

    private static let identity = FileIdentity(number: 1, created: .distantPast, kind: "NSFileTypeDirectory")

    private static func data(_ path: String, _ size: Int64, _ safety: Safety) -> AttachedItem {
        AttachedItem(
            url: url("Library/\(path)"),
            place: String(path.split(separator: "/")[0]),
            size: size,
            safety: safety,
            reason: safety == .safe ? "" : "Налаштування й дані: входи, листування, файли."
        )
    }

    static let packages = [
        package("mediakit", 54_400_000) { .brewFormula($0, prefix: brew, isMultiVersion: false) },
        package("OpenDesk", 845_800_000) { .brewCask($0, prefix: brew) },
    ]

    private static let brew = URL(filePath: "/opt/homebrew")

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
            CleanupEntry(item(docker[0]), operation: UUID(), date: today.addingTimeInterval(-300_000), state: .removed),
        ]
    }

    private static func item(_ finding: Finding) -> CleanupItem {
        CleanupItem(
            finding: finding,
            target: finding.command.map(CleanupTarget.command)
                ?? .file(finding.paths[0], identity),
            size: finding.attachments.isEmpty ? finding.removableBytes : finding.size ?? 0
        )
    }

    private static func package(
        _ name: String,
        _ size: Int64,
        _ make: (ToolPackage) -> CleanupCommand
    ) -> Finding {
        Finding(
            id: name,
            scanner: .installed,
            group: "Homebrew",
            title: name,
            summary: name,
            size: size,
            removal: ToolPackage(name: name.lowercased(), folder: brew).map { .command(make($0)) } ?? .unsupported,
            proposal: SafetyProposal(.review, because: "Ти встановив її сам.")
        )
    }

    private static func command(
        _ title: String,
        _ size: Int64,
        _ safety: Safety,
        _ command: CleanupCommand
    ) -> Finding {
        Finding(
            id: title,
            scanner: .disk,
            group: "Docker",
            title: title,
            summary: title,
            category: .docker,
            size: size * 2,
            reclaimable: size,
            owner: .apps([Owner.App(name: "Docker", bundleID: "com.docker.docker")]),
            removal: .command(command),
            proposal: SafetyProposal(safety, because: "Образи з реєстру завантажаться знову.")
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
