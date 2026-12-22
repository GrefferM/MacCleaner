import Foundation

public struct CleanupJournal: Sendable {
    private let file: URL

    public init(file: URL) {
        self.file = file
    }

    public func entries() throws -> [CleanupEntry] {
        do {
            return try JSONDecoder().decode([CleanupEntry].self, from: Data(contentsOf: file))
        } catch CocoaError.fileReadNoSuchFile {
            return []
        }
    }

    func save(_ entry: CleanupEntry) throws {
        var entries = try entries()

        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[index] = entry
        } else {
            entries.append(entry)
        }

        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(entries).write(to: file, options: .atomic)
    }
}
