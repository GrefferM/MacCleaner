import Core

extension Finding {
    var reclaimableBytes: Int64 { reclaimable ?? 0 }
    var unassessedBytes: Int64 { reclaimable == nil ? size ?? 0 : 0 }
    var rankBytes: Int64 { reclaimable ?? size ?? 0 }
}

extension Sequence<Finding> {
    var reclaimableBytes: Int64 { reduce(0) { $0 + $1.reclaimableBytes } }
    var unassessedBytes: Int64 { reduce(0) { $0 + $1.unassessedBytes } }
    var leaves: [Finding] { flatMap { $0.children ?? [$0] } }

    var safetyCounts: [Safety: Int] {
        reduce(into: [:]) { $0[$1.safety, default: 0] += 1 }
    }
}
