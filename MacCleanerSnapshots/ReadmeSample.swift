import Core
import Foundation

enum ReadmeSample {
    static let scanners = [
        StubScanner(id: .disk, findings: disk, coverage: DiskCategory.allCases.map { Coverage($0, .checked) }),
        StubScanner(id: .installed, findings: SampleFindings.installed),
        StubScanner(id: .leftovers, findings: SampleFindings.leftovers),
        StubScanner(id: .background, findings: SampleFindings.background),
        StubScanner(id: .memory, findings: memory),
        StubScanner(id: .system, findings: SampleFindings.system),
    ]

    private static let reasons: [DiskCategory: String] = [
        .models: "Модель доведеться завантажити знову.",
        .agents: "Розмови самі не відновляться.",
    ]

    static let focus = "disk.RubyMine 2026.2"

    static let cleanup = ["DerivedData", "RubyMine 2026.2", "npm", "Aida", "mini-7b"].compactMap { title in
        disk.first { $0.title == title }
    }

    private static let disk = SampleFindings.docker + [
        item("RubyMine 2026.2", "Library/Caches/JetBrains/RubyMine2026.2", 12_800_000_000, .ide, .safe, ide),
        item("CLion 2026.2", "Library/Caches/JetBrains/CLion2026.2", 4_100_000_000, .ide, .review),
        item("DerivedData", "Library/Developer/Xcode/DerivedData", 18_600_000_000, .xcode, .safe),
        item("Архіви", "Library/Developer/Xcode/Archives", 5_300_000_000, .xcode, .risky),
        item("npm", ".npm", 7_200_000_000, .caches, .safe),
        item("Homebrew", "Library/Caches/Homebrew", 3_400_000_000, .caches, .safe),
        item("go", "go/pkg/mod", 2_900_000_000, .caches, .safe),
        item("shop", "Projects/shop/node_modules", 6_400_000_000, .node, .safe),
        item("blog", "Projects/blog/node_modules", 3_800_000_000, .node, .safe),
        item("Aida", "Library/Application Support/Aida", 9_700_000_000, .agents, .review),
        item("mini-7b", ".models/mini-7b", 14_200_000_000, .models, .review),
        item("OpenDesk", "/Applications/OpenDesk.app", 41_000_000_000, .apps, .review),
        item("Відпустка.mov", "Movies/Відпустка.mov", 22_500_000_000, .other, .review),
    ]

    private static let ide = [
        FactSection("Звідки", [Fact("Програма", "RubyMine"), Fact("Встановлено", "2026.3")]),
        FactSection("Скільки", [Fact("Займає", "12,8 ГБ"), Fact("Можна звільнити", "12,8 ГБ")]),
    ]

    private static let memory = [
        app("Xcode", 2_900_000_000),
        app("Safari", 1_640_000_000),
    ]

    private static func item(
        _ title: String,
        _ path: String,
        _ size: Int64,
        _ category: DiskCategory,
        _ safety: Safety,
        _ facts: [FactSection] = []
    ) -> Finding {
        let url = path.hasPrefix("/") ? URL(filePath: path) : URL.homeDirectory.appending(path: path)

        return Finding(
            id: "disk.\(title)",
            scanner: .disk,
            group: title,
            title: title,
            summary: "Кеші й індекси старої версії. Програма вже працює на новішій і до них не звертається.",
            subtitle: facts.isEmpty ? nil : "стара версія, встановлено 2026.3",
            category: category,
            paths: [url],
            size: size,
            reclaimable: category == .apps ? nil : size,
            facts: facts,
            removal: .trash,
            proposal: SafetyProposal(safety, because: reasons[category] ?? title)
        )
    }

    private static func app(_ title: String, _ bytes: Int64) -> Finding {
        Finding(
            id: "memory.\(title)",
            scanner: .memory,
            group: "Програми",
            title: title,
            summary: title,
            load: Load(memoryBytes: bytes),
            proposal: SafetyProposal(.review, because: title)
        )
    }
}
