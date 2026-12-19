import Foundation

public struct FullDiskAccess: Sendable {
    private static let protectedFolders = ["Library/Safari", "Library/Mail", "Library/Messages"]

    private let files: any FileReading
    private let probes: [URL]

    public init(files: any FileReading, home: URL = .homeDirectory) {
        self.files = files
        probes = Self.protectedFolders.map { home.appending(path: $0) }
    }

    public var isGranted: Bool {
        probes.filter(files.exists).contains { (try? files.contents(of: $0)) != nil }
    }
}
