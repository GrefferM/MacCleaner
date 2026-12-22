public struct DockerVolumeName: Hashable, Sendable {
    public let value: String

    public init?(_ value: String) {
        guard value.wholeMatch(of: #/[A-Za-z0-9][A-Za-z0-9_.-]*/#) != nil else { return nil }

        self.value = value
    }
}
