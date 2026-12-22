import Core
import Foundation

struct AgentFolders: Sendable {
    private static let marked = [
        ".config", ".local/share", "Library/Application Support", "Library/Developer",
    ]

    private static let namedOnly = ["Library/Logs"]
    private static let sealed: Set<String> = [".ssh", ".gnupg", ".Trash", ".config", ".local", ".cache"]
    private static let signs: Set<String> = ["mcp", "skills", "agents", "conversations", "prompts"]
    private static let sessionSigns: Set<String> = ["agent", "sessions"]
    private static let transcriptFolders: Set<String> = ["projects", "sessions"]
    private static let transcriptDepth = 3

    let files: any FileReading
    let home: URL

    func all() throws -> [AgentFolder] {
        let hidden = files.children(of: home, includingHidden: true).filter { url in
            let name = url.lastPathComponent

            return name.hasPrefix(".") && !Self.sealed.contains(name)
        }

        let candidates = (hidden + Self.marked.flatMap(folders)).map(AgentFolder.init)
        var keys: Set<String> = []

        for folder in candidates where !folder.key.isEmpty {
            try Task.checkCancellation()

            if folder.name != IDEFindings.group, isAgent(folder) {
                keys.insert(folder.key)
            }
        }

        return (candidates + Self.namedOnly.flatMap(folders).map(AgentFolder.init)).filter { keys.contains($0.key) }
    }

    private func folders(in root: String) -> [URL] {
        files.children(of: home.appending(path: root))
    }

    private func isAgent(_ folder: AgentFolder) -> Bool {
        let children = files.children(of: folder.url, includingHidden: true)

        guard !children.isEmpty else { return false }

        return ([folder.url] + children).contains { hasSign($0.lastPathComponent) }
            || children.contains { child in
                Self.transcriptFolders.contains(child.lastPathComponent) && hasTranscripts(child, depth: 0)
            }
    }

    private func hasSign(_ name: String) -> Bool {
        let tokens = AgentFolder.tokens(name)

        return !tokens.isDisjoint(with: Self.signs) || tokens.isSuperset(of: Self.sessionSigns)
    }

    private func hasTranscripts(_ url: URL, depth: Int) -> Bool {
        let children = files.children(of: url)

        if children.contains(where: { $0.pathExtension == "jsonl" }) { return true }

        return depth < Self.transcriptDepth && children.contains { hasTranscripts($0, depth: depth + 1) }
    }
}
