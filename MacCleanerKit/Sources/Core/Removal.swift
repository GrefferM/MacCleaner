public enum Removal: Hashable, Codable, Sendable {
    case unsupported
    case trash
    case command(CleanupCommand)
    case blocked(String)
    case parts
}
