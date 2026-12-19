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
        simulators,
        location("projector", ".cache/projector", 6_228_000_000, .caches, .safe),
        location("swiftbox", ".cache/swiftbox", 2_684_000_000, .caches, .review),
        location("Globex", "Library/Caches/Globex", 2_255_000_000, .caches, .review),
        location("org.swift.swiftpm", "Library/Caches/org.swift.swiftpm", 1_288_000_000, .caches, .safe),
        location("com.globex.weightless", "Library/Caches/com.globex.weightless", 433_000_000, .caches, .review, [
            .ownerMissing,
        ]),
    ]

    static let simulators = Finding(
        id: "disk.xcode.Devices",
        scanner: .disk,
        group: "Xcode",
        title: "Симулятори",
        summary: "Пристрої симуляторів разом з даними встановлених на них застосунків.",
        category: .xcode,
        paths: [URL.homeDirectory.appending(path: "Library/Developer/CoreSimulator/Devices")],
        size: 9_080_000_000,
        reclaimable: 8_766_000_000,
        children: [
            device("iPhone 17", "iOS 27.3", 3_110_000_000),
            device("iPhone 17 Pro", "iOS 26.4", 3_110_000_000),
            device("iPhone 17", "iOS 26.4", 2_470_000_000),
            device("iPad mini (A20 Pro)", "iOS 27.3", 17_800_000),
            device("iPad Pro 11-inch (M5)", "iOS 27.3", 17_800_000),
            device("iPhone Air", "iOS 27.3", 17_800_000),
        ],
        proposal: SafetyProposal(.review, because: "Усередині дані застосунків.")
    )

    static let inspected = [
        CacheSample(
            title: "projector",
            path: ".cache/projector",
            size: 6_228_000_000,
            safety: .safe,
            summary: "Кеш інструмента projector: завантажені пакети й проміжні файли.",
            owner: "projector, інструмент командного рядка",
            match: "за інструментом у /opt/homebrew/bin",
            reason: "Інструмент відтворить кеш сам; втрата лише в часі.",
            ownerKind: .tool("projector")
        ),
        CacheSample(
            title: "JetBrains",
            path: "Library/Caches/JetBrains",
            size: 10_737_000_000,
            safety: .review,
            summary: "Кеш програми JetBrains.",
            owner: "CLion, PhpStorm, RubyMine",
            match: "за виробником в ідентифікаторі com.jetbrains.clion, com.jetbrains.phpstorm, "
                + "com.jetbrains.RubyMine",
            reason: "Програма відтворить кеш сама, але перед очищенням її краще закрити: "
                + "деякі програми тримають тут сесії.",
            ownerKind: .apps([
                Owner.App(name: "CLion", bundleID: "com.jetbrains.clion"),
                Owner.App(name: "PhpStorm", bundleID: "com.jetbrains.phpstorm"),
                Owner.App(name: "RubyMine", bundleID: "com.jetbrains.RubyMine"),
            ])
        ),
        CacheSample(
            title: "com.globex.weightless",
            path: "Library/Caches/com.globex.weightless",
            size: 433_000_000,
            safety: .review,
            summary: "Кеш програми з ідентифікатором com.globex.weightless, якої на цьому Mac немає.",
            owner: "немає (очікувався com.globex.weightless)",
            match: "ідентифікатор програми, якої немає в /Applications",
            reason: "Програму не знайдено, схоже на залишок; перевір, чи вона не встановлена деінде.",
            ownerKind: .missingApp("com.globex.weightless"),
            flags: [.ownerMissing]
        ),
        CacheSample(
            title: "swiftbox",
            path: ".cache/swiftbox",
            size: 2_684_000_000,
            safety: .review,
            summary: "Папка кешу swiftbox, власника якої не вдалося визначити.",
            owner: "не визначено",
            match: "назва не збігається з жодною встановленою програмою чи інструментом командного рядка",
            reason: "Власника не знайдено, але папка лежить серед кешів.",
            ownerKind: .unknown
        ),
    ]
    .map(\.finding)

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

    private static func device(_ title: String, _ system: String, _ size: Int64) -> Finding {
        Finding(
            id: "disk.xcode.simulator.\(title).\(system)",
            scanner: .disk,
            group: "Xcode",
            title: title,
            summary: "Симульований пристрій Xcode з даними встановлених на нього тестових застосунків.",
            subtitle: system,
            category: .xcode,
            paths: [URL.homeDirectory.appending(path: "Library/Developer/CoreSimulator/Devices/7A1C")],
            size: size,
            reclaimable: size,
            proposal: SafetyProposal(.review, because: "Усередині дані застосунків.")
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

private struct CacheSample {
    let title: String
    let path: String
    let size: Int64
    let safety: Safety
    let summary: String
    let owner: String
    let match: String
    let reason: String
    let ownerKind: Owner
    var flags: Set<Flag> = []

    var finding: Finding {
        let bytes = size.formatted(.byteCount(style: .file))

        return Finding(
            id: "disk.cache.\(path)",
            scanner: .disk,
            group: "Кеші",
            title: title,
            summary: summary,
            category: .caches,
            paths: [URL.homeDirectory.appending(path: path)],
            size: size,
            reclaimable: size,
            facts: [
                FactSection("Звідки", [Fact("Власник", owner), Fact("Як визначено", match)]),
                FactSection("Скільки", [Fact("Займає", bytes), Fact("Можна звільнити", bytes)]),
            ],
            flags: flags,
            owner: ownerKind,
            proposal: SafetyProposal(safety, because: reason)
        )
    }
}
