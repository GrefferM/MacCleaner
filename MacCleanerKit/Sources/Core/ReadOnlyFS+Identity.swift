import Foundation

extension ReadOnlyFS {
    public func identity(of url: URL) -> FileIdentity? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path(percentEncoded: false)),
            let number = attributes[.systemFileNumber] as? UInt64,
            let created = attributes[.creationDate] as? Date,
            let kind = attributes[.type] as? String
        else { return nil }

        return FileIdentity(number: number, created: created, kind: kind)
    }

    public func isWritable(_ url: URL) -> Bool {
        FileManager.default.isWritableFile(atPath: url.path(percentEncoded: false))
    }
}
