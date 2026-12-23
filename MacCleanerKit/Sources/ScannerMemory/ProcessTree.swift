struct ProcessTree {
    private static let launchd = 1

    private let nodes: [Int: ProcessNode]
    private let responsible: (Int) -> Int?

    init(_ nodes: [ProcessNode], responsible: @escaping (Int) -> Int?) {
        self.nodes = Dictionary(nodes.map { ($0.pid, $0) }) { first, _ in first }
        self.responsible = responsible
    }

    func groups() -> [(root: ProcessNode, members: [ProcessNode])] {
        Dictionary(grouping: nodes.values) { root(of: $0).pid }.compactMap { pid, members in
            nodes[pid].map { ($0, members) }
        }
    }

    private func root(of node: ProcessNode) -> ProcessNode {
        var current = node
        var seen: Set<Int> = [node.pid]

        while let owner = owner(of: current), seen.insert(owner.pid).inserted {
            current = owner
        }

        return current
    }

    private func owner(of node: ProcessNode) -> ProcessNode? {
        if let pid = responsible(node.pid), pid != node.pid, let owner = nodes[pid] { return owner }

        return node.parent > Self.launchd ? nodes[node.parent] : nil
    }
}
