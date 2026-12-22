import Core

struct QuickCleanup: Identifiable {
    enum Kind: Hashable {
        case everything
        case category(DiskCategory)
        case dockerCache
    }

    let kind: Kind
    let findings: [Finding]

    var id: Kind { kind }
    var size: Int64 { findings.reduce(0) { $0 + $1.removableBytes } }
}
