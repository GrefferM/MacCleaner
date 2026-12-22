import Foundation

extension Finding {
    public func without(_ ids: Set<ID>) -> Finding? {
        guard !ids.contains(id) else { return nil }

        guard let children, children.contains(where: { ids.contains($0.id) }) else { return self }

        let left = children.filter { !ids.contains($0.id) }

        guard !left.isEmpty else { return nil }

        var copy = self

        copy.children = left
        copy.size = left.reduce(0) { $0 + ($1.size ?? 0) }
        copy.reclaimable = left.reduce(0) { $0 + ($1.reclaimable ?? 0) }
        let amounts = amounts(to: copy)

        copy.facts = facts.map { section in
            FactSection(section.title, section.facts.map { Fact($0.label, amounts[$0.value] ?? $0.value) })
        }

        return copy
    }

    private func amounts(to other: Finding) -> [String: String] {
        let pairs = [(size, other.size), (reclaimable, other.reclaimable)].compactMap { old, new in
            old.map { (Self.text($0), Self.text(new ?? 0)) }
        }

        return Dictionary(pairs) { first, _ in first }
    }

    private static func text(_ bytes: Int64) -> String {
        bytes.formatted(.byteCount(style: .file))
    }
}
