import Foundation

struct ProcessNode: Sendable {
    let pid: Int
    let parent: Int
    let memory: Int64
    let path: String

    var name: String { URL(filePath: path).lastPathComponent }

    static func parse(_ text: String, footprint: (Int) -> Int64?) -> [ProcessNode] {
        text.split(whereSeparator: \.isNewline).compactMap { line in
            guard let match = line.wholeMatch(of: /\s*(\d+)\s+(\d+)\s+(\d+)\s+(.+)/),
                let pid = Int(match.1),
                let parent = Int(match.2),
                let rss = Int64(match.3)
            else { return nil }

            return ProcessNode(
                pid: pid,
                parent: parent,
                memory: footprint(pid) ?? rss * 1_024,
                path: String(match.4)
            )
        }
    }
}
