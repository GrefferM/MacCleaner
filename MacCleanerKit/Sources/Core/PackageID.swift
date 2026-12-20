public struct PackageID: Hashable, Sendable {
    public let value: String

    public init?(_ value: String) {
        guard value.wholeMatch(of: #/[A-Za-z0-9][A-Za-z0-9._+-]*/#) != nil else { return nil }

        self.value = value
    }
}
