enum ScannerState: Equatable {
    case idle
    case scanning(path: String?, fraction: Double?)
    case finished(isComplete: Bool)
    case failed(String)

    var isScanning: Bool {
        if case .scanning = self { return true }

        return false
    }

    var isFinished: Bool {
        if case .finished = self { return true }

        return false
    }

    var isDone: Bool {
        switch self {
        case .finished, .failed: true
        case .idle, .scanning: false
        }
    }
}
