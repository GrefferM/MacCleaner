import Foundation

public struct AppLoad: Identifiable, Equatable, Sendable {
    public let url: URL
    public let processor: Double
    public let memory: Int64

    public init(url: URL, processor: Double, memory: Int64) {
        self.url = url
        self.processor = processor
        self.memory = memory
    }

    public var id: URL { url }

    public var name: String {
        url.pathExtension == "app" ? url.deletingPathExtension().lastPathComponent : url.lastPathComponent
    }

    static func groups(
        _ samples: [ProcessSample],
        since earlier: [Int: Double],
        elapsed: Double,
        cores: Int,
        footprint: (Int) -> Int64?
    ) -> [AppLoad] {
        guard elapsed > 0, cores > 0 else { return [] }

        return Dictionary(grouping: samples) { bundle(of: $0.path) }
            .map { path, members in
                let time = members.reduce(0) { $0 + max(0, $1.time - (earlier[$1.pid] ?? $1.time)) }

                return AppLoad(
                    url: URL(filePath: path),
                    processor: time / elapsed / Double(cores),
                    memory: members.reduce(0) { $0 + (footprint($1.pid) ?? $1.memory) }
                )
            }
            .sorted { ($0.processor, $0.memory) > ($1.processor, $1.memory) }
    }

    private static func bundle(of path: String) -> String {
        guard let end = path.range(of: ".app/") else { return path }

        return String(path[..<path.index(before: end.upperBound)])
    }
}
