enum ScannerState: Equatable {
    case idle
    case scanning(path: String?, fraction: Double?)
    case finished(isComplete: Bool)
    case failed(String)
}
