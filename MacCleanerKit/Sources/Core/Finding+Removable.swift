extension Finding {
    public var command: CleanupCommand? {
        guard case let .command(command) = removal else { return nil }

        return command
    }

    public var removableBytes: Int64 {
        attachments.reduce((command?.isEstimate == true ? reclaimable : size) ?? 0) { $0 + $1.size }
    }
}
