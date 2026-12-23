enum ProcessMemory {
    private static let units: [Substring: Int64] = ["B": 1, "K": 1_024, "M": 1_048_576, "G": 1_073_741_824]

    static func parse(_ text: String) -> [Int: Int64] {
        let pairs = text.split(whereSeparator: \.isNewline).compactMap { line -> (Int, Int64)? in
            guard let match = line.wholeMatch(of: /\s*(\d+)\*?\s+(\d+)([BKMG])[+-]?\s*/),
                let pid = Int(match.1),
                let amount = Int64(match.2),
                let unit = units[match.3]
            else { return nil }

            return (pid, amount * unit)
        }

        return Dictionary(pairs) { first, _ in first }
    }
}
