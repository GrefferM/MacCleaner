import Core
import Foundation

struct UvFindings: Sendable {
    let files: any FileReading
    let home: URL

    func collect() async throws -> [Finding] {
        let pythons = UvPythons.all(files: files, home: home)
        let tools = files.children(of: home.appending(path: ".local/share/uv/tools"))
        let sizes = try await files.sizes(of: pythons.map(\.url) + tools)

        return pythons.map { python($0, size: sizes[$0.url]) } + tools.map { tool($0, size: sizes[$0]) }
    }

    private func python(_ python: UvPythons.Python, size: Int64?) -> Finding {
        let row = ToolRow(
            title: String(localized: .installedUvPythonTitle(version: python.version)),
            group: .installedUvGroup,
            source: .uvInstall,
            summary: .installedUvPythonSummary,
            proposal: SafetyProposal(.review, because: .installedUvPythonSafety),
            removal: removal(python.url, CleanupCommand.uvPython)
        )

        return row.finding(python.url, size: size)
    }

    private func removal(_ url: URL, _ command: (ToolPackage) -> CleanupCommand) -> Removal {
        .command(ToolPackage(name: url.lastPathComponent, folder: url).map(command), installedIn: files)
    }

    private func tool(_ url: URL, size: Int64?) -> Finding {
        let row = ToolRow(
            title: url.lastPathComponent,
            group: .installedUvGroup,
            source: .uvInstall,
            summary: .installedUvToolSummary,
            proposal: SafetyProposal(.review, because: .installedUvToolSafety),
            removal: removal(url, CleanupCommand.uvTool)
        )

        return row.finding(url, size: size)
    }
}
