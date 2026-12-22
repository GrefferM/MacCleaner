import Foundation

public struct SystemTrash: Trashing {
    public init() {}

    public func trash(_ url: URL) throws -> URL? {
        var trashed: NSURL?

        try FileManager.default.trashItem(at: url, resultingItemURL: &trashed)

        return trashed as URL?
    }

    public func restore(_ trashed: URL, to original: URL) throws {
        let parent = original.deletingLastPathComponent()

        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: trashed, to: original)
    }
}
