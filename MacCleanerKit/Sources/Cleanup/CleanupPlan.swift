public struct CleanupPlan: Sendable {
    public let items: [CleanupItem]
    public let refusals: [CleanupRefusal]

    public init(items: [CleanupItem], refusals: [CleanupRefusal]) {
        self.items = items
        self.refusals = refusals
    }

    public func confirmed(_ ids: Set<CleanupItem.ID>) -> ConfirmedPlan {
        ConfirmedPlan(items: items.filter { ids.contains($0.id) })
    }
}
