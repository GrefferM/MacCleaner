import Core
import Foundation

struct CacheSample {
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
