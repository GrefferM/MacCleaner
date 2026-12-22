extension Finding {
    public var command: CleanupCommand? {
        guard case let .command(command) = removal else { return nil }

        return command
    }

    public var removableBytes: Int64 {
        (command?.isEstimate == true ? reclaimable : size) ?? 0
    }
}
