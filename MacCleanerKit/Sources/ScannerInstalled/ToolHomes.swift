import Core
import Foundation
import Inventory

struct ToolHomes {
    private static let containers: Set<String> = [".Trash", ".cache", ".local", ".config", ".ssh", ".gnupg"]
    private static let searchDepth = 5
    private static let executableLimit = 400

    let files: any FileReading
    let home: URL

    func all(traces: [ShellTrace], claimed: [URL]) -> [ToolHome] {
        let apps = appNames()
        let candidates = hidden() + shared() + traced(traces)
        var homes: [String: ToolHome] = [:]
        var order: [String] = []

        for root in candidates where !claimed.contains(where: { root.isSameOrInside($0) }) {
            let name = ToolHome.normalized(root.lastPathComponent)

            guard !name.isEmpty else { continue }

            let executables = executables(in: root)

            guard !executables.isEmpty else { continue }

            let isGit = files.exists(root.appending(path: ".git"))

            if homes[name] == nil {
                order.append(name)
                homes[name] = ToolHome(
                    name: name,
                    roots: [root],
                    executables: executables,
                    isGit: isGit,
                    isAppNamed: apps.contains(name)
                )
            } else {
                homes[name]?.roots.append(root)
                homes[name]?.executables += executables
            }
        }

        return order.compactMap { homes[$0] }
    }

    private func appNames() -> Set<String> {
        Set(AppBundles.all(files: files, home: home).flatMap { app in
            let id = AppBundles.info(of: app, files: files)?["CFBundleIdentifier"] as? String ?? ""

            return [AppBundles.name(of: app), String(id.split(separator: ".").last ?? "")]
                .map(ToolHome.normalized)
                .filter { !$0.isEmpty }
        })
    }

    private func hidden() -> [URL] {
        files.children(of: home, includingHidden: true).filter {
            $0.lastPathComponent.hasPrefix(".") && !Self.containers.contains($0.lastPathComponent)
        }
    }

    private func shared() -> [URL] {
        [".local/share", ".config"].flatMap { files.children(of: home.appending(path: $0)) }
    }

    private func traced(_ traces: [ShellTrace]) -> [URL] {
        traces.map(\.path)
            .filter { $0.lastPathComponent == "bin" && $0.isInside(home) }
            .map { $0.deletingLastPathComponent() }
            .filter { !$0.lastPathComponent.hasPrefix(".") && $0.isInside(home) }
    }

    private func executables(in root: URL) -> [(url: URL, depth: Int)] {
        var found: [(url: URL, depth: Int)] = []
        var queue = [(url: root, depth: 0)]

        while !queue.isEmpty, found.count < Self.executableLimit {
            let folder = queue.removeFirst()

            for child in files.children(of: folder.url) {
                if files.isExecutable(child) {
                    found.append((child, folder.depth + 1))
                } else if folder.depth + 1 < Self.searchDepth {
                    queue.append((child, folder.depth + 1))
                }
            }
        }

        return found
    }
}
