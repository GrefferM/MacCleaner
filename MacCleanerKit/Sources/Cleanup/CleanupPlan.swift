public struct CleanupPlan: Sendable {
    public let items: [CleanupItem]
    public let refusals: [CleanupRefusal]

    public var size: Int64 { items.reduce(0) { $0 + $1.size } }

    public func confirmed() -> ConfirmedPlan {
        ConfirmedPlan(items: items)
    }
}
