import Foundation

public enum DockerSize {
    private static let multipliers: [String: Double] = [
        "B": 1, "kB": 1e3, "KB": 1e3, "MB": 1e6, "GB": 1e9, "TB": 1e12,
    ]

    public static func bytes(_ text: String) -> Int64? {
        let value = text.split(separator: " ").first.map(String.init) ?? ""

        guard let unitStart = value.firstIndex(where: \.isLetter),
            let number = Double(value[..<unitStart]),
            let multiplier = multipliers[String(value[unitStart...])]
        else { return nil }

        return Int64((number * multiplier).rounded())
    }
}
