public protocol Scanning: Sendable {
    var id: ScannerID { get }

    func scan() -> AsyncThrowingStream<ScanEvent, any Error>
}
