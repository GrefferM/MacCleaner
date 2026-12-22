import Core

public protocol ToolRunning: Sendable {
    func run(_ command: CleanupCommand) async throws -> Int64?
}
