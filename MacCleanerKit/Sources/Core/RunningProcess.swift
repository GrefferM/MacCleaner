import Foundation

public struct RunningProcess: Sendable {
    public let pid: Int
    public let cpu: Double
    public let memory: Int64
    public let path: String

    public var name: String { URL(filePath: path).lastPathComponent }

    public static func parse(_ text: String) -> [RunningProcess] {
        text.split(whereSeparator: \.isNewline).compactMap { line in
            guard let match = line.wholeMatch(of: /\s*(\d+)\s+([\d.,]+)\s+(\d+)\s+(.+)/),
                let pid = Int(match.1),
                let rss = Int64(match.3)
            else { return nil }

            let cpu = Double(match.2.replacing(",", with: ".")) ?? 0

            return RunningProcess(pid: pid, cpu: cpu, memory: rss * 1_024, path: String(match.4))
        }
    }
}
