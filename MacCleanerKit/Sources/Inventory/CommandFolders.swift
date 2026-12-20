import Core
import Foundation

public enum CommandFolders {
    private static let systemRoots = ["/System", "/usr/bin", "/bin", "/usr/sbin", "/sbin", "/Library/Apple", "/var"]
        .map { URL(filePath: $0) }

    public static func all(traces: [ShellTrace], files: any FileReading, home: URL) -> [URL] {
        let standard = [URL(filePath: "/usr/local/bin")] + [".local/bin", "bin"].map { home.appending(path: $0) }
        let traced = traces.map(\.path).filter { $0.lastPathComponent == "bin" }
        var seen: Set<[String]> = []

        return (standard + traced + pathsD(files))
            .filter { folder in
                !systemRoots.contains { folder.isSameOrInside($0) } && seen.insert(folder.components).inserted
            }
    }

    private static func pathsD(_ files: any FileReading) -> [URL] {
        files.children(of: URL(filePath: "/etc/paths.d")).flatMap { file in
            ((try? files.data(at: file)).flatMap { String(bytes: $0, encoding: .utf8) } ?? "")
                .split(whereSeparator: \.isNewline)
                .map { URL(filePath: $0.trimmingCharacters(in: .whitespaces)) }
        }
    }
}
