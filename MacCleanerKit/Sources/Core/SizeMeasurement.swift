public struct SizeMeasurement: Sendable {
    public let bytes: Int64
    public let unreadable: [UnreadablePath]

    public init(bytes: Int64, unreadable: [UnreadablePath] = []) {
        self.bytes = bytes
        self.unreadable = unreadable
    }
}
