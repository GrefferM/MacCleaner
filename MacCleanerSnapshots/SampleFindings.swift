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

    static let installed = [
        PackageSample(
            title: "x86_64-demo-gcc",
            group: "Формули, встановлені тобою",
            version: "16.2.0",
            size: 412_000_000
        ),
        PackageSample(title: "mediakit", group: "Формули, встановлені тобою", version: "9.0.1_1", size: 58_300_000),
        PackageSample(
            title: "pagekit",
            group: "Формули, встановлені тобою",
            version: "26.11.0",
            size: 31_200_000,
            flags: [.unused]
        ),
        PackageSample(
            title: "OpenDesk",
            group: "Програми й утиліти з cask",
            version: "26.8.2",
            size: 1_020_000_000
        ),
        PackageSample(title: "keyring", group: "Залежності", version: "2.5.24_1", size: 14_800_000, safety: .safe),
        PackageSample(title: "framedec", group: "Залежності", version: "1.5.4", size: 2_100_000, safety: .protected),
    ].map(\.finding)

    static let leftovers = [
        LeftoverSample(
            title: "com.boxapp.BOX",
            group: "Від видалених програм",
            path: "~/Library/Containers/com.boxapp.BOX",
            status: "видалена",
            size: 2_730_000_000
        ),
        LeftoverSample(
            title: "org.peers.transfer",
            group: "Від видалених програм",
            path: "~/Library/Preferences/org.peers.transfer.plist",
            status: "видалена",
            size: 12_288
        ),
        LeftoverSample(
            title: "code",
            group: "Биті посилання",
            path: "/usr/local/bin/code → /Applications/Vector Studio Code.app",
            status: "ціль зникла",
            size: nil,
            safety: .safe
        ),
        LeftoverSample(
            title: ".kit",
            group: "Осиротілі конфіги",
            path: "~/.kit",
            status: "не знайдено",
            size: 33_230_848,
            safety: .protected
        ),
    ].map(\.finding)

    static let system = [
        SettingSample(
            id: "siri",
            title: "Siri",
            status: "Вимкнено",
            summary: "Голосовий асистент. Навіть вимкнений, тримає фонові служби для підказок, диктування й пошуку.",
            load: Load(cpuPercent: 0.4, memoryBytes: 182_000_000),
            safety: .review,
            evidence: ["Вимкнено, але працюють процеси (9): разом 0,4% CPU і 182 МБ пам'яті"]
        ),
        SettingSample(
            id: "spotlight",
            title: "Spotlight",
            status: "Індексує",
            summary: "Індексує файли для пошуку, зокрема теки проєктів з node_modules і DerivedData.",
            load: Load(cpuPercent: 12.5, memoryBytes: 240_000_000),
            safety: .review
        ),
        SettingSample(
            id: "analytics",
            title: "Аналітика й діагностика",
            status: "Не надсилається",
            summary: "Звіти про збої й використання для Apple і розробників програм."
        ),
    ].map(\.finding)

    static let background = [
        AgentSample(
            title: "DockerHelper",
            group: "Об'єкти входу",
            path: "/Applications/Docker.app",
            signer: "Docker Inc (9BNSXJN65R)",
            state: .loaded
        ),
        AgentSample(
            title: "com.globex.GlobexUpdater.wake",
            group: "Агенти користувача",
            path: "~/Library/LaunchAgents/com.globex.GlobexUpdater.wake.plist",
            signer: "Globex LLC (F6G7H8J9K0)",
            state: .loaded
        ),
        AgentSample(
            title: "com.globex.keystone.agent",
            group: "Агенти користувача",
            path: "~/Library/LaunchAgents/com.globex.keystone.agent.plist",
            signer: "невідомо",
            state: .notLoaded,
            safety: .protected
        ),
        AgentSample(
            title: "com.docker.vmnetd",
            group: "Глобальні агенти й демони",
            path: "/Library/LaunchDaemons/com.docker.vmnetd.plist",
            signer: "Docker Inc (9BNSXJN65R)",
            state: .running(pid: 412),
            safety: .risky,
            load: Load(cpuPercent: 0.4, memoryBytes: 19_070_976)
        ),
        AgentSample(
            title: "org.opennet.client",
            group: "Глобальні агенти й демони",
            path: "/Library/LaunchDaemons/org.opennet.client.plist",
            signer: "OpenNet Inc. (A1B2C3D4E5)",
            state: .enabled
        ),
    ]
    .map(\.finding)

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
            removal: .trash,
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
