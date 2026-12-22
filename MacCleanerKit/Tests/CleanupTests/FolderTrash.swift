import Cleanup
import Foundation

struct FolderTrash: Trashing {
    let folder: URL

    func trash(_ url: URL) throws -> URL? {
        let target = folder.appending(path: UUID().uuidString)

        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: url, to: target)

        return target
    }

    func restore(_ trashed: URL, to original: URL) throws {
        try SystemTrash().restore(trashed, to: original)
    }
}
