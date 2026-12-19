public enum Owner: Hashable, Sendable {
    public struct App: Hashable, Sendable {
        public let name: String
        public let bundleID: String

        public init(name: String, bundleID: String) {
            self.name = name
            self.bundleID = bundleID
        }
    }

    case apps([App])
    case tool(String)
    case missingApp(String)
    case macOS
    case unknown
}
