package protocol CommandLaunching: Sendable {
    func launch(_ executables: [String], _ arguments: [String], timeout: Duration) async throws -> CommandOutput
}
