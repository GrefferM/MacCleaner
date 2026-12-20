import Core
import Foundation

struct ToolFindings: Sendable {
    private struct Row {
        let title: String
        let group: LocalizedStringResource
        let source: Source
        let summary: LocalizedStringResource
        let proposal: SafetyProposal
    }

    let files: any FileReading
    let home: URL
    var now = Date.now

    func collect() async throws -> [Finding] {
        let goTools = executables(in: home.appending(path: "go/bin"))
        let pythons = UvPythons.all(files: files, home: home)
        let tools = children(home.appending(path: ".local/share/uv/tools"))
        let sizes = try await files.sizes(of: goTools + pythons.map(\.url) + tools)

        return goTools.map { goTool($0, size: sizes[$0]) }
            + pythons.map { python($0, size: sizes[$0.url]) }
            + tools.map { uvTool($0, size: sizes[$0]) }
    }

    private func goTool(_ url: URL, size: Int64?) -> Finding {
        let opened = files.lastOpened(url)
        let isStale = opened.map { $0 < Staleness.since(now) } ?? false
        let usage = opened.map { Fact(.installedFactLastOpened, $0.formatted(date: .long, time: .omitted)) }

        let row = Row(
            title: url.lastPathComponent,
            group: .installedGoGroup,
            source: .goInstall,
            summary: .installedGoSummary,
            proposal: SafetyProposal(.review, because: .installedGoSafety)
        )

        return finding(url, row: row, size: size, isStale: isStale, usage: [usage].compactMap(\.self))
    }

    private func python(_ python: UvPythons.Python, size: Int64?) -> Finding {
        let row = Row(
            title: String(localized: .installedUvPythonTitle(version: python.version)),
            group: .installedUvGroup,
            source: .uvInstall,
            summary: .installedUvPythonSummary,
            proposal: SafetyProposal(.review, because: .installedUvPythonSafety)
        )

        return finding(python.url, row: row, size: size)
    }

    private func uvTool(_ url: URL, size: Int64?) -> Finding {
        let row = Row(
            title: url.lastPathComponent,
            group: .installedUvGroup,
            source: .uvInstall,
            summary: .installedUvToolSummary,
            proposal: SafetyProposal(.review, because: .installedUvToolSafety)
        )

        return finding(url, row: row, size: size)
    }

    private func finding(_ url: URL, row: Row, size: Int64?, isStale: Bool = false, usage: [Fact] = []) -> Finding {
        let reclaimable = isStale ? size : nil

        return Finding(
            id: "installed.tool.\(url.path(percentEncoded: false))",
            scanner: .installed,
            group: String(localized: row.group),
            title: row.title,
            summary: String(localized: row.summary),
            paths: [url],
            size: size,
            reclaimable: reclaimable,
            source: row.source,
            facts: [
                FactSection(.installedFactsUsage, usage),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ],
            flags: isStale ? [.unused] : [],
            owner: .tool(row.title),
            proposal: row.proposal
        )
    }

    private func executables(in url: URL) -> [URL] {
        children(url).filter { (try? files.contents(of: $0))?.isEmpty != false }
    }

    private func children(_ url: URL) -> [URL] {
        ((try? files.contents(of: url)) ?? [])
            .filter { !$0.lastPathComponent.hasPrefix(".") }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}
