extension ProcessRunning {
    public func text(_ command: AllowedCommand) async -> String {
        guard let output = try? await run(command) else { return "" }

        return output.text
    }
}
