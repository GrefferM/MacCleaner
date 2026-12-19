public protocol ProcessRunning: Sendable {
    func run(_ command: AllowedCommand) async throws -> CommandOutput
}
