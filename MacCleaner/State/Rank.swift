struct Rank: Comparable {
    let reclaimable: Int64?
    let size: Int64?

    static func < (lhs: Rank, rhs: Rank) -> Bool {
        (lhs.reclaimable ?? -1, lhs.size ?? 0) < (rhs.reclaimable ?? -1, rhs.size ?? 0)
    }
}
