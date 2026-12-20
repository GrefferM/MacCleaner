import Core
import Foundation

struct CommandFolders {
    private static let systemRoots = ["/System", "/usr/bin", "/bin", "/usr/sbin", "/sbin", "/Library/Apple", "/var"]
        .map { URL(filePath: $0) }

    let files: any FileReading
    let home: URL

    func commands(traces: [ShellTrace], homes: [ToolHome], claimed: [URL]) -> [URL] {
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
            .flatMap { files.children(of: $0) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private func pathsD() -> [URL] {
        files.children(of: URL(filePath: "/etc/paths.d")).flatMap { file in
            ((try? files.data(at: file)).flatMap { String(bytes: $0, encoding: .utf8) } ?? "")
                .split(whereSeparator: \.isNewline)
                .map { URL(filePath: $0.trimmingCharacters(in: .whitespaces)) }
        }
    }
}
