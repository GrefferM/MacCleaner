import Core
import Foundation

struct AgentFindings: Sendable {
    private static let linkFolder = ".local/bin"

    let files: any FileReading
    let runner: any ProcessRunning
    let home: URL

    private var group: String { String(localized: .agentsGroup) }

    func collect() async throws -> [Finding] {
        let index = OwnerIndex(files: files, home: home)
        let reader = AgentParts(files: files, used: await usedPrograms())
        let folders = try AgentFolders(files: files, home: home).all()

        let parts = try folders.map { folder in
            isLogs(folder) ? [AgentPart(kind: .temporary, paths: [folder.url])] : try reader.parts(of: folder)
        }

        let urls = Set(folders.map(\.url) + parts.flatMap { $0.flatMap(\.paths) })
        let sizes = try await files.sizes(of: Array(urls), skippingUnreadable: true)
        let agents = Dictionary(grouping: zip(folders, parts).map { ($0, $1) }) { $0.0.key }

        return agents.values
            .compactMap { finding(for: $0, index: index, sizes: sizes) }
            .sorted { ($0.size ?? 0) > ($1.size ?? 0) }
    }

    private func usedPrograms() async -> [URL] {
        let output = try? await runner.run(.processes)
        let running = output.map { RunningProcess.parse(String(bytes: $0.stdout, encoding: .utf8) ?? "") } ?? []
        let linked = files.children(of: home.appending(path: Self.linkFolder)).map(files.resolved)

        return linked + running.map { URL(filePath: $0.path) }
    }

    private func isLibrary(_ folder: AgentFolder) -> Bool {
        folder.url.isInside(home.appending(path: "Library"))
    }

    private func isLogs(_ folder: AgentFolder) -> Bool {
        folder.url.deletingLastPathComponent().lastPathComponent == "Logs"
    }

    private func finding(
        for agent: [(AgentFolder, [AgentPart])],
        index: OwnerIndex,
        sizes: [URL: Int64]
    ) -> Finding? {
        let children = agent.flatMap { folder, parts in
            self.children(of: folder, parts: parts, owner: owner(of: folder, index: index), sizes: sizes)
        }

        guard let name = (agent.first { isLibrary($0.0) } ?? agent.first)?.0.name,
            children.contains(where: { ($0.reclaimable ?? 0) > 0 })
        else { return nil }

        let size = children.reduce(0) { $0 + ($1.size ?? 0) }
        let reclaimable = children.reduce(0) { $0 + ($1.reclaimable ?? 0) }

        return Finding(
            id: "disk.agent.\(name.lowercased())",
            scanner: .disk,
            group: group,
            title: name,
            summary: String(localized: .agentSummary(name: name)),
            category: .agents,
            size: size,
            reclaimable: reclaimable,
            facts: [FactSection.amount(size: size, reclaimable: reclaimable)],
            owner: children.first?.owner,
            children: children,
            removal: .parts,
            proposal: SafetyProposal(.review, because: .agentSafety)
        )
    }

    private func children(
        of folder: AgentFolder,
        parts: [AgentPart],
        owner: Owner,
        sizes: [URL: Int64]
    ) -> [Finding] {
        let measured = parts.compactMap { part -> (AgentPart, Int64)? in
            let paths = part.paths.filter { sizes[$0] != nil || part.kind == .versions }

            guard paths.contains(where: { sizes[$0] != nil }) else { return nil }

            return (AgentPart(kind: part.kind, paths: paths), paths.reduce(0) { $0 + (sizes[$1] ?? 0) })
        }

        let rest = (sizes[folder.url] ?? 0) - measured.reduce(0) { $0 + $1.1 }
        let all = measured + (rest > 0 ? [(AgentPart(kind: .rest, paths: [folder.url]), rest)] : [])

        return all.map { child(of: folder, part: $0, size: $1, owner: owner) }
    }

    private func child(of folder: AgentFolder, part: AgentPart, size: Int64, owner: Owner) -> Finding {
        let isKept = part.kind == .rest

        return Finding(
            id: "disk.agent.\(folder.url.path(percentEncoded: false)).\(part.kind)",
            scanner: .disk,
            group: group,
            title: String(localized: part.kind.title),
            summary: String(localized: part.kind.summary),
            subtitle: folder.url.tildePath(home: home),
            category: .agents,
            paths: part.paths,
            size: size,
            reclaimable: isKept ? 0 : size,
            facts: [FactSection.amount(size: size, reclaimable: isKept ? 0 : size)],
            flags: part.kind == .machines ? [.needsQuit] : [],
            owner: owner,
            removal: isKept ? .unsupported : .trash,
            proposal: part.kind.proposal
        )
    }

    private func owner(of folder: AgentFolder, index: OwnerIndex) -> Owner {
        if !isLibrary(folder), index.tools[folder.key] != nil {
            return .tool(folder.key)
        }

        return index.owner(of: folder.name).kind
    }
}
