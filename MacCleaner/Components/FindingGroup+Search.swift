import Core

extension FindingGroup {
    func searched(_ query: String) -> FindingGroup? {
        guard !query.isEmpty, !title.localizedStandardContains(query) else { return self }

        var group = self

        group.findings = findings.filter { $0.matches(query) }

        return group.findings.isEmpty ? nil : group
    }
}
