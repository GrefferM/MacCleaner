import Core

struct CleanupPresence: Sendable {
    let files: any FileReading
    var disabled: Set<String> = []

    func isPresent(_ entry: CleanupEntry) -> Bool {
        switch entry.state {
        case .trashed: entry.trashed.map { files.identity(of: $0) == entry.identity } ?? false
        case .disabled: entry.service.map(disabled.contains) ?? false
        case .started, .removed, .restored, .failed: false
        }
    }

    func reconciled(_ entry: CleanupEntry) -> CleanupEntry {
        guard !isPresent(entry), wasReturned(entry) else { return entry }

        var returned = entry

        returned.state = .restored(nil)

        return returned
    }

    private func wasReturned(_ entry: CleanupEntry) -> Bool {
        switch entry.state {
        case .trashed: entry.original.map { files.identity(of: $0) == entry.identity } ?? false
        case .disabled: true
        case .started, .removed, .restored, .failed: false
        }
    }
}
