import Foundation

public struct FullDiskAccess: Sendable {
    private let files: any FileReading
    private let probe: URL

    public init(files: any FileReading, home: URL = .homeDirectory) {
        self.files = files
        probe = home.appending(path: "Library/Application Support/com.apple.TCC/TCC.db")
    }

    public var isGranted: Bool {
        files.canOpen(probe)
    }
}
