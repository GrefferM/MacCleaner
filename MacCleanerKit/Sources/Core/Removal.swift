public enum Removal: Hashable, Sendable {
    case unsupported
    case trash
    case command(String)
    case parts
}
