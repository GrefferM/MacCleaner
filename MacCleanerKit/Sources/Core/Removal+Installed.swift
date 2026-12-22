extension Removal {
    package static func command(_ command: CleanupCommand?, installedIn files: any FileReading) -> Removal {
        guard let command else { return .unsupported }

        return command.isInstalled(files) ? .command(command) : .blocked(String(localized: .removalToolMissing))
    }
}
