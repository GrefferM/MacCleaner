public enum Removal: Hashable, Sendable {
    case unsupported
    case trash
    case command(CleanupCommand)
    case tool(String)
    case blocked(String)
    case parts
}
