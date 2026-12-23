extension AsyncThrowingStream where Element == ScanEvent, Failure == any Error {
    public static func scan(_ body: @escaping @Sendable (Continuation) async throws -> Void) -> Self {
        Self { continuation in
            let task = Task {
                do {
                    try await body(continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in task.cancel() }
        }
    }

    public static func scan(
        _ place: String,
        collect: @escaping @Sendable () async throws -> [Finding]
    ) -> Self {
        scan { continuation in
            continuation.yield(.progress(path: place, fraction: nil))

            for finding in try await collect() {
                continuation.yield(.finding(finding))
            }
        }
    }
}
