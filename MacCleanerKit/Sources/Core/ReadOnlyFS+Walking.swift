import Foundation

extension ReadOnlyFS {
    private static let sizeKeys: Set<URLResourceKey> = [.isRegularFileKey, .totalFileAllocatedSizeKey]
    private static let batch = 256

    public func directories(named name: String, in root: URL, excluding excluded: [URL]) throws -> [URL] {
        let skipped = Set(excluded.map(\.components))

        let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants],
            errorHandler: { _, _ in true }
        )

        var found: [URL] = []

        try Self.forEach(enumerator) { url in
            guard (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else { return }

            if skipped.contains(url.components) {
                enumerator?.skipDescendants()
            } else if url.lastPathComponent == name {
                found.append(url)
                enumerator?.skipDescendants()
            }
        }

        return found
    }

    public func largeItems(
        in root: URL,
        atLeast minimum: Int64,
        excluding excluded: [URL],
        skipping names: Set<String>
    ) throws -> [LargeItem] {
        let keys: Set<URLResourceKey> = [
            .isDirectoryKey, .isPackageKey, .isRegularFileKey, .totalFileAllocatedSizeKey, .contentModificationDateKey,
        ]

        let skipped = Set(excluded.map(\.components))

        let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: Array(keys),
            options: [.skipsHiddenFiles, .skipsPackageDescendants],
            errorHandler: { _, _ in true }
        )

        var found: [LargeItem] = []

        try Self.forEach(enumerator) { url in
            guard let values = try? url.resourceValues(forKeys: keys) else { return }

            if values.isDirectory == true, names.contains(url.lastPathComponent) || skipped.contains(url.components) {
                enumerator?.skipDescendants()
            } else if let item = largeItem(url, values: values), item.size >= minimum {
                found.append(item)
            }
        }

        return found
    }

    private func largeItem(_ url: URL, values: URLResourceValues) -> LargeItem? {
        let size: Int64?

        if values.isRegularFile == true {
            size = values.totalFileAllocatedSize.map(Int64.init)
        } else if values.isPackage == true, url.pathExtension != "app" {
            size = try? allocatedSize(of: url).bytes
        } else {
            size = nil
        }

        return size.map { LargeItem(url: url, size: $0, modified: values.contentModificationDate) }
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

        try Self.forEach(enumerator) { file in
            guard let values = try? file.resourceValues(forKeys: Self.sizeKeys), values.isRegularFile == true else {
                return
            }

            bytes += Int64(values.totalFileAllocatedSize ?? 0)
        }

        return SizeMeasurement(bytes: bytes, unreadable: unreadable)
    }

    private static func forEach(
        _ enumerator: FileManager.DirectoryEnumerator?,
        _ body: (URL) throws -> Void
    ) throws {
        var hasNext = true

        while hasNext {
            try Task.checkCancellation()

            hasNext = try autoreleasepool {
                for _ in 0..<batch {
                    guard let url = enumerator?.nextObject() as? URL else { return false }

                    try body(url)
                }

                return true
            }
        }
    }
}
