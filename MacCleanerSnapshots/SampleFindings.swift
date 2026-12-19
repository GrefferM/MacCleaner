import Core
import Foundation

enum SampleFindings {
    static let docker = [
        Finding(
            id: "disk.docker.diskImage",
            scanner: .disk,
            group: "Docker",
            title: "Віртуальний диск Docker",
            summary: "Віртуальний диск Docker Desktop.",
            subtitle: "образи, контейнери, томи й кеш збірки",
            category: .docker,
            size: 30_000_000_000,
            reclaimable: 6_390_000_000,
            children: dockerContents,
            proposal: SafetyProposal(.risky, because: "Файл містить усі дані Docker.")
        ),
    ]

    static let dockerContents = [
        sample("Образи", "14 шт., використовується 6", 12_400_000_000, 3_200_000_000, .review),
        sample("Контейнери", "9 шт., запущено 0", 850_000_000, 850_000_000, .review),
        sample("Томи", "5 шт., підключено 2", 1_600_000_000, 240_000_000, .risky),
        sample("Кеш збірки", "120 шт., використовується 0", 5_500_000_000, 2_100_000_000, .safe),
    ]

    static let dockerStopped = [
        Finding(
            id: "disk.docker.diskImage",
            scanner: .disk,
            group: "Docker",
            title: "Віртуальний диск Docker",
            summary: "Що з цього можна звільнити, порахує лише Docker: запусти його й проскануй знову.",
            subtitle: "Docker не запущений",
            category: .docker,
            size: 87_800_000_000,
            proposal: SafetyProposal(.risky, because: "Файл містить усі дані Docker.")
        ),
    ]

    static let developer = [
        location("DerivedData", "Library/Developer/Xcode/DerivedData", 627_100_000, .xcode, .safe),
        location("Симулятори", "Library/Developer/CoreSimulator/Devices", 9_080_000_000, .xcode, .review),
        location("projector", ".cache/projector", 6_228_000_000, .caches, .safe),
        location("swiftbox", ".cache/swiftbox", 2_684_000_000, .caches, .review),
        location("Globex", "Library/Caches/Globex", 2_255_000_000, .caches, .review),
        location("org.swift.swiftpm", "Library/Caches/org.swift.swiftpm", 1_288_000_000, .caches, .safe),
        location("com.globex.weightless", "Library/Caches/com.globex.weightless", 433_000_000, .caches, .review, [
            .ownerMissing,
        ]),
    ]

    private static func location(
        _ title: String,
        _ path: String,
        _ size: Int64,
        _ category: DiskCategory,
        _ safety: Safety,
        _ flags: Set<Flag> = []
    ) -> Finding {
        Finding(
            id: "disk.\(path)",
            scanner: .disk,
            group: title,
            title: title,
            summary: title,
            category: category,
            paths: [URL.homeDirectory.appending(path: path)],
            size: size,
            reclaimable: safety == .protected ? nil : size,
            flags: flags,
            proposal: SafetyProposal(safety, because: title)
        )
    }

    private static func sample(
        _ title: String,
        _ subtitle: String,
        _ size: Int64,
        _ reclaimable: Int64,
        _ safety: Safety
    ) -> Finding {
        Finding(
            id: "disk.docker.\(title)",
            scanner: .disk,
            group: "Docker",
            title: title,
            summary: title,
            subtitle: subtitle,
            category: .docker,
            size: size,
            reclaimable: reclaimable,
            proposal: SafetyProposal(safety, because: title)
        )
    }
}
