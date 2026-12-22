public enum ScannerID: CaseIterable, Codable, Sendable {
    case disk
    case installed
    case leftovers
    case background
    case system
}
