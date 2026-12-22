import Core
import Foundation

struct SpaceMeter: Sendable {
    let files: any FileReading
    let url: URL
    var interval = Duration.seconds(1)
    var attempts = 15

    @concurrent
    func freed(since before: Int64) async -> Int64? {
        var last = before
        var isShrinking = false

        for _ in 0..<attempts {
            try? await Task.sleep(for: interval)

            guard let current = size() else { return nil }

            if isShrinking, current >= last { return before - current }

            isShrinking = current < last && current < before
            last = min(last, current)
        }

        return last < before ? before - last : nil
    }

    func size() -> Int64? {
        try? files.allocatedSize(of: url).bytes
    }
}
