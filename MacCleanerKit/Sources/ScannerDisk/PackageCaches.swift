import Core
import Foundation

struct PackageCaches: Sendable {
    let runner: any ProcessRunning
    let home: URL

    func collect() async -> [ReportedCache] {
        let reported = await withTaskGroup(of: [ReportedCache].self) { group in
            for command in AllowedCommand.packageCaches {
                group.addTask { await reported(by: command) }
            }

            return await group.reduce(into: []) { $0 += $1 }
        }

        return reported.sorted { $0.url.path(percentEncoded: false) < $1.url.path(percentEncoded: false) }
    }

    private func reported(by command: AllowedCommand) async -> [ReportedCache] {
        await runner.text(command).split(whereSeparator: \.isNewline).compactMap { line in
            let path = line.trimmingCharacters(in: .whitespaces)

            guard path.hasPrefix("/") else { return nil }

            let url = URL(filePath: path).standardizedFileURL

            guard url.isInside(home) else { return nil }

            return ReportedCache(url: url, command: command)
        }
    }
}
