import Core

extension Finding {
    func matches(_ query: String) -> Bool {
        guard !query.isEmpty else { return true }

        let fields = [title, group, subtitle ?? "", status ?? ""] + paths.map(\.displayPath)

        let matchesItself = fields.contains { $0.localizedStandardContains(query) }

        return matchesItself || (children ?? []).contains { $0.matches(query) }
    }
}
