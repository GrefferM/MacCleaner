import Core

extension Finding {
    var reclaimableBytes: Int64 { reclaimable ?? 0 }
    var unassessedBytes: Int64 { reclaimable == nil ? size ?? 0 : 0 }
    var rank: Rank { Rank(reclaimable: reclaimable, size: size) }
}

extension Sequence<Finding> {
    var reclaimableBytes: Int64 { reduce(0) { $0 + $1.reclaimableBytes } }
    var unassessedBytes: Int64 { reduce(0) { $0 + $1.unassessedBytes } }
    var memoryBytes: Int64 { reduce(0) { $0 + ($1.load?.memoryBytes ?? 0) } }
    var leaves: [Finding] { flatMap { $0.children ?? [$0] } }
    var byReclaimable: [Finding] { sorted { $0.rank > $1.rank } }

    var safetyCounts: [Safety: Int] {
        reduce(into: [:]) { $0[$1.safety, default: 0] += 1 }
    }
}
