import Core
import Foundation
import Inventory

struct OutsideFindings: Sendable {
    private static let systemRoots = ["/System", "/usr/bin", "/bin", "/usr/sbin", "/sbin", "/Library/Apple", "/var"]
        .map { URL(filePath: $0) }
    private static let frameworks = URL(filePath: "/Library/Frameworks")
    private static let homebrewParts = ["Cellar", "Caskroom", "opt", "Homebrew"]

    let files: any FileReading
    let home: URL
    var now = Date.now

    func collect(receipts: [PackageReceipt], claimed: [URL]) async throws -> [Finding] {
        let traces = ShellTraces.read(files: files, home: home)
        var homes = ToolHomes(files: files, home: home).all(traces: traces, claimed: claimed, apps: appNames())
        let owned = Set(receipts.flatMap(\.paths).map(\.components))
        let foreign = homebrewRoots() + claimed + [Self.frameworks]
        var loose: [URL] = []

        for entry in entries(traces: traces, homes: homes, claimed: claimed) {
            let target = files.resolved(entry)

            if let index = homes.firstIndex(where: { $0.contains(target) }) {
                homes[index].links.append(entry)
            } else if isLoose(entry, target: target, owned: owned, foreign: foreign) {
                loose.append(entry)
            }
        }

        homes = homes.filter { tool in
            !tool.isAppNamed || !tool.links.isEmpty || traces.contains { tool.contains($0.path) }
        }

        let sizes = try await files.sizes(of: homes.flatMap(\.roots) + loose, skippingUnreadable: true)

        return homes.map { tool($0, traces: traces, sizes: sizes) }
            + loose.map { copied($0, traces: traces, size: sizes[$0]) }
    }

    private func entries(traces: [ShellTrace], homes: [ToolHome], claimed: [URL]) -> [URL] {
        let standard = [URL(filePath: "/usr/local/bin")] + [".local/bin", "bin"].map { home.appending(path: $0) }
        let traced = traces.map(\.path).filter { $0.lastPathComponent == "bin" }
        var seen: Set<[String]> = []

        return (standard + traced + pathsD())
            .filter { folder in
                !Self.systemRoots.contains { folder.isSameOrInside($0) }
                    && !claimed.contains { folder.isSameOrInside($0) }
                    && !homes.contains { $0.contains(folder) }
                    && seen.insert(folder.components).inserted
            }
            .flatMap { ((try? files.contents(of: $0)) ?? []).filter { !$0.lastPathComponent.hasPrefix(".") } }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private func isLoose(_ entry: URL, target: URL, owned: Set<[String]>, foreign: [URL]) -> Bool {
        files.isExecutable(target)
            && !owned.contains(entry.components)
            && !owned.contains(target.components)
            && !target.components.contains { $0.hasSuffix(".app") || $0 == "node_modules" }
            && !foreign.contains { target.isSameOrInside($0) }
    }

    private func pathsD() -> [URL] {
        let folder = URL(filePath: "/etc/paths.d")

        return ((try? files.contents(of: folder)) ?? []).flatMap { file in
            ((try? files.data(at: file)).flatMap { String(bytes: $0, encoding: .utf8) } ?? "")
                .split(whereSeparator: \.isNewline)
                .map { URL(filePath: $0.trimmingCharacters(in: .whitespaces)) }
        }
    }

    private func homebrewRoots() -> [URL] {
        Homebrew.prefixes.flatMap { prefix in
            files.exists(prefix.appending(path: ".git"))
                ? [prefix]
                : Self.homebrewParts.map { prefix.appending(path: $0) }
        }
    }

    private func appNames() -> Set<String> {
        Set(AppBundles.all(files: files, home: home).flatMap { app in
            let id = AppBundles.info(of: app, files: files)?["CFBundleIdentifier"] as? String ?? ""

            return [AppBundles.name(of: app), String(id.split(separator: ".").last ?? "")]
                .map(ToolHome.normalized)
                .filter { !$0.isEmpty }
        })
    }

    private func tool(_ tool: ToolHome, traces: [ShellTrace], sizes: [URL: Int64]) -> Finding {
        let size = tool.roots.compactMap { sizes[$0] }.reduce(0, +)
        let main = tool.main
        let trace = traces.first { trace in tool.contains(trace.path) || tool.links.contains { isIn($0, trace) } }
        let place = tool.roots[0].tildePath(home: home)
        let title = main?.lastPathComponent ?? tool.title
        let opened = tool.executables.compactMap { files.lastOpened($0.url) }.max()

        return finding(
            Row(
                id: "installed.home.\(tool.roots[0].path(percentEncoded: false))",
                title: tool.isGit ? tool.title : title,
                group: tool.isGit ? .installedGitGroup : .installedScriptGroup,
                source: tool.isGit ? .gitClone : .curlScript,
                summary: tool.isGit ? .installedGitSummary(place: place) : .installedScriptSummary(place: place),
                    proposal: SafetyProposal(.review, because: .installedScriptSafety),
                main: main,
                trace: trace,
                installed: files.created(tool.roots[0]),
                opened: opened
            ),
            paths: tool.roots + tool.links,
            size: size > 0 ? size : nil
        )
    }

    private func isIn(_ url: URL, _ trace: ShellTrace) -> Bool {
        url.deletingLastPathComponent().components == trace.path.components
    }

    private func copied(_ url: URL, traces: [ShellTrace], size: Int64?) -> Finding {
        finding(
            Row(
                id: "installed.copy.\(url.path(percentEncoded: false))",
                title: url.lastPathComponent,
                group: .installedCopyGroup,
                source: .manualCopy,
                summary: .installedCopySummary(place: url.deletingLastPathComponent().tildePath(home: home)),
                proposal: SafetyProposal(.review, because: .installedCopySafety),
                main: url,
                trace: traces.first { isIn(url, $0) },
                installed: files.created(url),
                opened: files.lastOpened(url)
            ),
            paths: [url],
            size: size
        )
    }

    private struct Row {
        let id: String
        let title: String
        let group: LocalizedStringResource
        let source: Source
        let summary: LocalizedStringResource
        let proposal: SafetyProposal
        let main: URL?
        let trace: ShellTrace?
        let installed: Date?
        let opened: Date?
    }

    private func finding(_ row: Row, paths: [URL], size: Int64?) -> Finding {
        let opened = row.opened
        let isStale = opened.map { $0 < Staleness.since(now) } ?? false
        let reclaimable = isStale ? size : nil
        let shell = row.trace.map {
            String(localized: .installedShellTrace(file: $0.file.tildePath(home: home), line: $0.line))
        } ?? String(localized: .installedShellNone)
        let usage = opened.map { Fact(.installedFactLastOpened, $0.formatted(date: .long, time: .omitted)) }

        return Finding(
            id: row.id,
            scanner: .installed,
            group: String(localized: row.group),
            title: row.title,
            summary: String(localized: row.summary),
            subtitle: row.main?.tildePath(home: home),
            paths: paths,
            size: size,
            reclaimable: reclaimable,
            source: row.source,
            facts: [
                FactSection(
                    .installedFactsOrigin,
                    [
                        Fact(.installedFactInstalled, row.installed?.formatted(date: .long, time: .omitted) ?? "—"),
                        Fact(.installedFactShell, shell),
                    ]
                ),
                FactSection(.installedFactsUsage, [usage].compactMap(\.self)),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ],
            flags: isStale ? [.unused] : [],
            owner: .tool(row.title),
            proposal: row.proposal
        )
    }
}
