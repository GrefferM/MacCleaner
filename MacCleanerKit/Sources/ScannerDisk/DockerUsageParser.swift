import Foundation

public enum DockerUsageParser {
    public enum ParseError: Error, Equatable {
        case notText
        case malformedLine(String)
        case malformedSize(String)
    }

    private static let multipliers: [String: Double] = [
        "B": 1, "kB": 1e3, "KB": 1e3, "MB": 1e6, "GB": 1e9, "TB": 1e12,
    ]

    public static func parse(_ output: Data) throws -> [DockerUsage] {
        guard let text = String(bytes: output, encoding: .utf8) else { throw ParseError.notText }

        let decoder = JSONDecoder()

        return try text
            .split(whereSeparator: \.isNewline)
            .compactMap { line in
                guard let row = try? decoder.decode(DockerUsageRow.self, from: Data(line.utf8)) else {
                    throw ParseError.malformedLine(String(line))
                }

                guard let kind = DockerUsage.Kind(rawValue: row.type) else { return nil }

                return DockerUsage(
                    kind: kind,
                    size: try bytes(row.size),
                    reclaimable: try bytes(row.reclaimable),
                    total: Int(row.totalCount) ?? 0,
                    active: Int(row.active) ?? 0
                )
            }
    }

    static func bytes(_ text: String) throws -> Int64 {
        let value = text.split(separator: " ").first.map(String.init) ?? ""

        guard let unitStart = value.firstIndex(where: \.isLetter),
            let number = Double(value[..<unitStart]),
            let multiplier = multipliers[String(value[unitStart...])]
        else { throw ParseError.malformedSize(text) }

        return Int64((number * multiplier).rounded())
    }
}
