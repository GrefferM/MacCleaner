import Foundation

public actor ScanArchiveStore {
    private let file: URL

    public init(file: URL) {
        self.file = file
    }

    nonisolated public func load() -> ScanArchive? {
        guard let data = try? Data(contentsOf: file) else { return nil }

        return try? JSONDecoder().decode(ScanArchive.self, from: data)
    }

    public func save(_ archive: ScanArchive) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(archive).write(to: file, options: .atomic)
    }
}
