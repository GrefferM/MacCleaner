import Core

struct StubScanner: Scanning {
    let id: ScannerID
    let findings: [Finding]

    func scan() -> AsyncThrowingStream<ScanEvent, any Error> {
        let findings = findings

        return AsyncThrowingStream { continuation in
            findings.forEach { continuation.yield(.finding($0)) }
            continuation.finish()
        }
    }
}
