import CoreServices
import Foundation

public struct ReadOnlyFS: FileReading {
    private static let sizeKeys: Set<URLResourceKey> = [.isRegularFileKey, .totalFileAllocatedSizeKey]

    public init() {}

    public func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }

    public func contents(of directory: URL) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
    }

    public func data(at url: URL) throws -> Data {
        try Data(contentsOf: url)
    }

    public func canOpen(_ url: URL) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return false }

        try? handle.close()

        return true
    }

    public func directories(named name: String, in root: URL, excluding excluded: [URL]) throws -> [URL] {
        let skipped = Set(excluded.map(\.components))

        let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants],
            errorHandler: { _, _ in true }
        )

        var found: [URL] = []

        while let url = enumerator?.nextObject() as? URL {
            try Task.checkCancellation()

            guard (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else { continue }

            if skipped.contains(url.components) {
                enumerator?.skipDescendants()
            } else if url.lastPathComponent == name {
                found.append(url)
                enumerator?.skipDescendants()
            }
        }

        return found
    }

    public func lastUsed(_ url: URL) -> Date? {
        guard let item = MDItemCreateWithURL(kCFAllocatorDefault, url as CFURL) else { return nil }

        return MDItemCopyAttribute(item, kMDItemLastUsedDate) as? Date
    }

    public func allocatedSize(of url: URL) throws -> SizeMeasurement {
        let root = try url.resourceValues(forKeys: Self.sizeKeys)

        if root.isRegularFile == true {
            return SizeMeasurement(bytes: Int64(root.totalFileAllocatedSize ?? 0))
        }

        var unreadable: [UnreadablePath] = []

        let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: Array(Self.sizeKeys),
            options: [],
            errorHandler: { failed, error in
                unreadable.append(
                    UnreadablePath(path: failed.path(percentEncoded: false), reason: error.localizedDescription)
                )

                return true
            }
        )

        var bytes: Int64 = 0

        while let file = enumerator?.nextObject() as? URL {
            try Task.checkCancellation()

            guard let values = try? file.resourceValues(forKeys: Self.sizeKeys), values.isRegularFile == true else {
                continue
            }

            bytes += Int64(values.totalFileAllocatedSize ?? 0)
        }

        return SizeMeasurement(bytes: bytes, unreadable: unreadable)
    }
}

extension ReadOnlyFS: VolumeReading {
    private static let volumeKeys: Set<URLResourceKey> = [
        .volumeTotalCapacityKey,
        .volumeAvailableCapacityForImportantUsageKey,
    ]

    public func usage(of url: URL) throws -> VolumeUsage {
        let values = try url.resourceValues(forKeys: Self.volumeKeys)

        return VolumeUsage(
            total: Int64(values.volumeTotalCapacity ?? 0),
            available: values.volumeAvailableCapacityForImportantUsage ?? 0
        )
    }
}
