import Core
import Foundation

struct GoFindings: Sendable {
    let files: any FileReading
    let home: URL
    var now = Date.now

    func collect() async throws -> [Finding] {
        let tools = files.children(of: home.appending(path: "go/bin")).filter(files.isExecutable)
        let sizes = try await files.sizes(of: tools)

        return tools.map { finding($0, size: sizes[$0]) }
    }

    private func finding(_ url: URL, size: Int64?) -> Finding {
        let opened = files.lastOpened(url)
        let isStale = opened.map { $0 < Staleness.since(now) } ?? false
        let usage = opened.map { Fact(.installedFactLastOpened, $0.formatted(date: .long, time: .omitted)) }

        let row = ToolRow(
            title: url.lastPathComponent,
            group: .installedGoGroup,
            source: .goInstall,
            summary: .installedGoSummary,
            proposal: SafetyProposal(.review, because: .installedGoSafety),
            removal: .trash
        )

        return row.finding(url, size: size, isStale: isStale, usage: [usage].compactMap(\.self))
    }
}
