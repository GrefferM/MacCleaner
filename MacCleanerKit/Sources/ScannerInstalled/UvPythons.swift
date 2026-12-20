import Core
import Foundation

struct UvPythons {
    struct Python {
        let url: URL
        let version: String
    }

    static func root(home: URL) -> URL {
        home.appending(path: ".local/share/uv/python")
    }

    static func all(files: any FileReading, home: URL) -> [Python] {
        var seen: Set<String> = []

        return ((try? files.contents(of: root(home: home))) ?? [])
            .filter { !$0.lastPathComponent.hasPrefix(".") }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
            .map { $0.resolvingSymlinksInPath() }
            .filter { seen.insert($0.path(percentEncoded: false)).inserted }
            .map { Python(url: $0, version: version(of: $0)) }
    }

    private static func version(of url: URL) -> String {
        String(url.lastPathComponent.split(separator: "-").dropFirst().first ?? "")
    }
}
