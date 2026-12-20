import Foundation

extension FileReading {
    public func size(of url: URL) throws -> Int64? {
        guard exists(url) else { return nil }

        let bytes = try allocatedSize(of: url).bytes

        return bytes > 0 ? bytes : nil
    }

    @concurrent
    public func sizes(of urls: [URL], skippingUnreadable: Bool = false) async throws -> [URL: Int64] {
        let width = max(ProcessInfo.processInfo.activeProcessorCount, 2)

        return try await withThrowingTaskGroup(of: (URL, Int64?).self) { group in
            var pending = urls.makeIterator()
            var sizes: [URL: Int64] = [:]

            for _ in 0..<width {
                guard let url = pending.next() else { break }

                group.addTask { (url, try measure(url, skippingUnreadable: skippingUnreadable)) }
            }

            while let (url, size) = try await group.next() {
                sizes[url] = size

                if let next = pending.next() {
                    group.addTask { (next, try self.measure(next, skippingUnreadable: skippingUnreadable)) }
                }
            }

            return sizes
        }
    }

    private func measure(_ url: URL, skippingUnreadable: Bool) throws -> Int64? {
        do {
            return try size(of: url)
        } catch let error as CancellationError {
            throw error
        } catch {
            guard skippingUnreadable else { throw error }

            return nil
        }
    }
}
