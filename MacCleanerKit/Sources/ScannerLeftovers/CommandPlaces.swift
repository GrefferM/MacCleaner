import Core
import Foundation
import Inventory

enum CommandPlaces {
    static func all(files: any FileReading, home: URL) -> [URL] {
        let traces = ShellTraces.read(files: files, home: home)
        var seen: Set<[String]> = []

        let folders = CommandFolders.all(traces: traces, files: files, home: home)
            + Homebrew.prefixes.map { $0.appending(path: "bin") }

        return folders.filter { seen.insert($0.components).inserted }
    }
}
