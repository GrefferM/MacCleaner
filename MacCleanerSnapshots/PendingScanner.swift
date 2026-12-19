import Core

struct PendingScanner: Scanning {
    let id: ScannerID
    let findings: [Finding]
    let path: String
    let fraction: Double

    func scan() -> AsyncThrowingStream<ScanEvent, any Error> {
        let findings = findings
        let path = path
        let fraction = fraction

        return AsyncThrowingStream { continuation in
            continuation.yield(.progress(path: path, fraction: fraction))
            findings.forEach { continuation.yield(.finding($0)) }
        }
    }
}
