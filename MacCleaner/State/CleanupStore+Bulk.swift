import Core

extension CleanupStore {
    func toggleAll(_ findings: [Finding]) {
        let ids = Set(findings.bulkMarkable.map(\.id))

        setMarked(ids.isSubset(of: marked) ? marked.subtracting(ids) : marked.union(ids))
    }
}
