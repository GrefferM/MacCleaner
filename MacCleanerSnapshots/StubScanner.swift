import Core

struct StubScanner: Scanning {
    let id: ScannerID
    let findings: [Finding]
    var coverage: [Coverage] = []

    func scan() -> AsyncThrowingStream<ScanEvent, any Error> {
        let findings = findings
        let coverage = coverage

        return AsyncThrowingStream { continuation in
            findings.forEach { continuation.yield(.finding($0)) }
            coverage.forEach { continuation.yield(.coverage($0)) }
            continuation.finish()
        }
    }
}
