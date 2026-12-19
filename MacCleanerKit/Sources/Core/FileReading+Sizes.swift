import Foundation

extension FileReading {
    public func size(of url: URL) throws -> Int64? {
        guard exists(url) else { return nil }

        let bytes = try allocatedSize(of: url).bytes

        return bytes > 0 ? bytes : nil
    }

    @concurrent
    public func sizes(of urls: [URL]) async throws -> [URL: Int64] {
        let width = max(ProcessInfo.processInfo.activeProcessorCount, 2)

        return try await withThrowingTaskGroup(of: (URL, Int64?).self) { group in
            var pending = urls.makeIterator()
            var sizes: [URL: Int64] = [:]

            for _ in 0..<width {
                guard let url = pending.next() else { break }

                group.addTask { (url, try size(of: url)) }
            }

            while let (url, size) = try await group.next() {
                sizes[url] = size

                if let next = pending.next() {
                    group.addTask { (next, try self.size(of: next)) }
                }
            }

            return sizes
        }
    }
}
