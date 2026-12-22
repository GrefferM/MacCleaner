import Foundation

struct ProcessSample: Sendable {
    let pid: Int
    let time: Double
    let memory: Int64
    let path: String

    static func parse(_ text: String) -> [ProcessSample] {
        text.split(whereSeparator: \.isNewline).compactMap { line in
            guard let match = line.wholeMatch(of: /\s*(\d+)\s+([\d:.,]+)\s+(\d+)\s+(.+)/),
                let pid = Int(match.1),
                let rss = Int64(match.3)
            else { return nil }

            return ProcessSample(pid: pid, time: seconds(match.2), memory: rss * 1_024, path: String(match.4))
        }
    }

    private static func seconds(_ time: Substring) -> Double {
        time.replacing(",", with: ".").split(separator: ":").reduce(0) { $0 * 60 + (Double($1) ?? 0) }
    }
}
