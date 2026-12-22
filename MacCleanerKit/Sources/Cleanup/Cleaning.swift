import Core

public protocol Cleaning: Sendable {
    func plan(_ findings: [Finding]) async throws -> CleanupPlan
    func run(_ plan: ConfirmedPlan, onChange: @Sendable (CleanupEntry) async -> Void) async throws
    func restore(_ id: CleanupEntry.ID) async throws -> CleanupEntry
    func entries() async throws -> [CleanupEntry]
    func present() async throws -> Set<CleanupEntry.ID>
}
