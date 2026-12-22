import Core
import Foundation

struct AgentParts: Sendable {
    private static let temporary: Set<String> = [
        "tmp", "temp", "log", "logs", "debug", "telemetry", "crashpad", "crashes",
    ]

    private static let history: Set<String> = [
        "projects", "sessions", "conversations", "transcripts", "history", "brain", "chats", "threads",
    ]

    private static let kept: Set<String> = [
        "plugins", "skills", "extensions", "memory", "memories", "agents", "commands", "hooks", "config", "settings",
        "rules", "auth", "credentials", "bin", "lib", "modules", "worktrees", "indexeddb",
    ]

    private static let memory: Set<String> = ["memory", "memories"]
    private static let buildExtensions: Set<String> = ["xctestproducts", "xcresult"]
    private static let maximumDepth = 2
    private static let moduleCache = "ModuleCache.noindex"

    let files: any FileReading
    let used: [URL]

    func parts(of folder: AgentFolder) throws -> [AgentPart] {
        var found: [AgentPart.Kind: [URL]] = [:]

        try walk(folder.url, depth: 0, into: &found)

        return AgentPart.Kind.allCases.compactMap { kind in
            found[kind].map { AgentPart(kind: kind, paths: $0) }
        }
    }

    private func walk(_ url: URL, depth: Int, into found: inout [AgentPart.Kind: [URL]]) throws {
        for child in files.children(of: url) {
            try Task.checkCancellation()

            let tokens = AgentFolder.tokens(child.lastPathComponent)

            guard tokens.isDisjoint(with: Self.kept), !Self.isVersion(child) else { continue }

            let children = files.children(of: child, includingHidden: true)

            guard !children.isEmpty, !children.contains(where: { $0.lastPathComponent == ".git" }) else { continue }

            if holdsBuilds(children) {
                found[.builds, default: []].append(child)
            } else if children.contains(where: Self.isVersion) {
                found[.versions, default: []] += oldVersions(children.filter(Self.isVersion))

                try walk(child, depth: depth + 1, into: &found)
            } else if tokens.contains("vm") {
                found[.machines, default: []].append(child)
            } else if !tokens.isDisjoint(with: Self.history) {
                found[.history, default: []] += withoutMemory(child, depth: 0)
            } else if isTemporary(tokens) {
                found[depth == 0 ? .temporary : .nested, default: []].append(child)
            } else if depth < Self.maximumDepth {
                try walk(child, depth: depth + 1, into: &found)
            }
        }
    }

    private func isTemporary(_ tokens: Set<String>) -> Bool {
        !tokens.isDisjoint(with: Self.temporary) || tokens.contains { $0.hasSuffix("cache") || $0.hasSuffix("caches") }
    }

    private func withoutMemory(_ url: URL, depth: Int) -> [URL] {
        guard holdsMemory(url, depth: depth) else { return [url] }

        return files.children(of: url, includingHidden: true)
            .filter { !Self.isMemory($0) }
            .flatMap { withoutMemory($0, depth: depth + 1) }
    }

    private func holdsMemory(_ url: URL, depth: Int) -> Bool {
        let children = files.children(of: url, includingHidden: true)

        return children.contains(where: Self.isMemory)
            || depth < Self.maximumDepth && children.contains { holdsMemory($0, depth: depth + 1) }
    }

    private static func isMemory(_ url: URL) -> Bool {
        !AgentFolder.tokens(url.lastPathComponent).isDisjoint(with: memory)
    }

    private func holdsBuilds(_ children: [URL]) -> Bool {
        children.contains { child in
            child.lastPathComponent == Self.moduleCache || Self.buildExtensions.contains(child.pathExtension)
        }
    }

    private func oldVersions(_ versions: [URL]) -> [URL] {
        let sorted = versions.sorted { lhs, rhs in
            lhs.lastPathComponent.compare(rhs.lastPathComponent, options: .numeric) == .orderedAscending
        }

        return sorted.dropLast().filter { version in
            !used.contains { $0.isSameOrInside(version) || $0.isSameOrInside(files.resolved(version)) }
        }
    }

    private static func isVersion(_ url: URL) -> Bool {
        url.lastPathComponent.wholeMatch(of: /v?\d+\.\d+\.\d+([@+-].*)?/) != nil
    }
}
