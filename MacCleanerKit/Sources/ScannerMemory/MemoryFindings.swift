import Core
import Foundation

struct MemoryFindings {
    private enum Kind: Int {
        case app
        case background
        case system
    }

    private struct Holder {
        let kind: Kind
        let app: RunningApp?
        let path: String
        let members: [ProcessNode]

        var memory: Int64 { members.reduce(0) { $0 + $1.memory } }
    }

    private static let systemRoots = ["/System/", "/usr/", "/bin/", "/sbin/", "/Library/Apple/", "/Library/Developer/"]
    private static let ownRoot = "/usr/local/"
    private static let finder = "com.apple.finder"
    private static let visibleSystem: Int64 = 50_000_000
    private static let details = 8

    let apps: [RunningApp]
    var selfID = Bundle.main.bundleIdentifier

    func collect(_ tree: ProcessTree) -> [Finding] {
        let holders = merged(tree.groups()).sorted { ($0.kind.rawValue, -$0.memory) < ($1.kind.rawValue, -$1.memory) }
        let small = holders.filter { $0.kind == .system && $0.memory < Self.visibleSystem }
        let visible = holders.filter { $0.kind != .system || $0.memory >= Self.visibleSystem }

        return visible.map(finding) + (small.isEmpty ? [] : [rest(small.flatMap(\.members))])
    }

    private func merged(_ groups: [(root: ProcessNode, members: [ProcessNode])]) -> [Holder] {
        let known = Dictionary(apps.map { ($0.pid, $0) }) { first, _ in first }

        return Dictionary(grouping: groups) { bundle(of: $0.root.path) }.map { path, parts in
            let app = parts.lazy.compactMap { known[$0.root.pid] }.first

            return Holder(
                kind: kind(of: app, path: path),
                app: app,
                path: path,
                members: parts.flatMap(\.members)
            )
        }
    }

    private func kind(of app: RunningApp?, path: String) -> Kind {
        if let app, app.isRegular, app.bundleID != Self.finder { return .app }

        let isSystem = Self.systemRoots.contains(where: path.hasPrefix) && !path.hasPrefix(Self.ownRoot)

        return isSystem || !path.hasPrefix("/") ? .system : .background
    }

    private func bundle(of path: String) -> String {
        guard let end = path.range(of: ".app/") else { return path }

        return String(path[..<path.index(before: end.upperBound)])
    }

    private func finding(_ holder: Holder) -> Finding {
        let url = URL(filePath: holder.path)
        let fallback = url.pathExtension == "app" ? url.deletingPathExtension() : url
        let bundleName = fallback.lastPathComponent
        let name = holder.kind == .background ? bundleName : holder.app?.name ?? bundleName
        let isSelf = holder.app.map { $0.bundleID == selfID } ?? false

        return Finding(
            id: "memory.\(holder.path)",
            scanner: .memory,
            group: String(localized: group(holder.kind)),
            title: name,
            summary: String(localized: summary(holder.kind)),
            paths: holder.path.hasPrefix("/") ? [url] : [],
            load: Load(memoryBytes: holder.memory),
            status: holder.members.count.formatted(),
            facts: facts(holder.members, memory: holder.memory),
            owner: owner(holder, name: name),
            service: holder.kind == .app && !isSelf
                ? holder.app.map { .app(bundleID: $0.bundleID) }
                : nil,
            proposal: proposal(holder.kind, isSelf: isSelf)
        )
    }

    private func rest(_ members: [ProcessNode]) -> Finding {
        let memory = members.reduce(0) { $0 + $1.memory }

        return Finding(
            id: "memory.system.rest",
            scanner: .memory,
            group: String(localized: .memoryGroupSystem),
            title: String(localized: .memoryRestTitle),
            summary: String(localized: .memoryRestSummary),
            load: Load(memoryBytes: memory),
            status: members.count.formatted(),
            facts: facts(members, memory: memory),
            owner: .macOS,
            proposal: proposal(.system, isSelf: false)
        )
    }

    private func facts(_ members: [ProcessNode], memory: Int64) -> [FactSection] {
        let named = Dictionary(grouping: members, by: \.name)
            .map { name, nodes in (name: name, count: nodes.count, memory: nodes.reduce(0) { $0 + $1.memory }) }
            .sorted { ($0.memory, $1.name) > ($1.memory, $0.name) }
            .prefix(Self.details)

        return [
            FactSection(
                .memoryFactsAmount,
                [
                    Fact(.memoryFactMemory, memory.formatted(.byteCount(style: .memory))),
                    Fact(.memoryFactProcesses, members.count.formatted()),
                ]
            ),
            FactSection(
                .memoryFactsInside,
                named.map {
                    Fact(
                        $0.count > 1 ? "\($0.name) × \($0.count)" : $0.name,
                        $0.memory.formatted(.byteCount(style: .memory))
                    )
                }
            ),
        ]
    }

    private func owner(_ holder: Holder, name: String) -> Owner {
        if let app = holder.app, holder.kind != .system {
            return .apps([Owner.App(name: name, bundleID: app.bundleID)])
        }

        return holder.kind == .system ? .macOS : .tool(name)
    }

    private func group(_ kind: Kind) -> LocalizedStringResource {
        switch kind {
        case .app: .memoryGroupApps
        case .background: .memoryGroupBackground
        case .system: .memoryGroupSystem
        }
    }

    private func summary(_ kind: Kind) -> LocalizedStringResource {
        switch kind {
        case .app: .memoryAppSummary
        case .background: .memoryBackgroundSummary
        case .system: .memorySystemSummary
        }
    }

    private func proposal(_ kind: Kind, isSelf: Bool) -> SafetyProposal {
        switch kind {
        case .app: SafetyProposal(.review, because: isSelf ? .memorySelfSafety : .memoryAppSafety)
        case .background: SafetyProposal(.risky, because: .memoryBackgroundSafety)
        case .system: SafetyProposal(.protected, because: .memorySystemSafety)
        }
    }
}
