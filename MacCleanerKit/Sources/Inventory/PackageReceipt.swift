import Core
import Foundation

public struct PackageReceipt: Sendable {
    public let id: String
    public let version: String
    public let installed: Date?
    public let root: URL
    public let paths: [URL]

    public var vendor: String { id.split(separator: ".").prefix(2).joined(separator: ".") }

    public var leaves: [URL] {
        let parents = Set(paths.map { Array($0.components.dropLast()) })

        return paths.filter { !parents.contains($0.components) }
    }

    public var idVersion: String? {
        id.split(separator: "-").last.map(String.init).flatMap { $0.wholeMatch(of: #/[0-9][0-9.]*/#) != nil ? $0 : nil }
    }

    public static let applePrefix = "com.apple."

    @concurrent
    public static func all(runner: any ProcessRunning) async -> [PackageReceipt] {
        let ids = await text(.packages, runner)
            .split(whereSeparator: \.isNewline)
            .map(String.init)
            .filter { !$0.hasPrefix(applePrefix) }
            .compactMap(PackageID.init)

        return await withTaskGroup(of: PackageReceipt?.self) { group in
            for id in ids {
                group.addTask { await read(id, runner: runner) }
            }

            return await group.compactMap(\.self).reduce(into: []) { $0.append($1) }.sorted { $0.id < $1.id }
        }
    }

    private static func read(_ id: PackageID, runner: any ProcessRunning) async -> PackageReceipt? {
        async let info = runner.run(.packageInfo(id))
        async let files = text(.packageFiles(id), runner)

        guard let data = try? await info.stdout,
            let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else { return nil }

        let location = [plist["volume"] as? String ?? "/", plist["install-location"] as? String ?? ""]
        let root = location.joined(separator: "/")

        return PackageReceipt(
            id: id.value,
            version: plist["pkg-version"] as? String ?? "",
            installed: (plist["install-time"] as? Int).map { Date(timeIntervalSince1970: TimeInterval($0)) },
            root: absolute(root, ""),
            paths: await files.split(whereSeparator: \.isNewline).map { absolute(root, String($0)) }
        )
    }

    private static func absolute(_ root: String, _ path: String) -> URL {
        URL(filePath: "/\(root)/\(path)".replacing(#/\/{2,}/#, with: "/"))
    }

    private static func text(_ command: AllowedCommand, _ runner: any ProcessRunning) async -> String {
        guard let output = try? await runner.run(command) else { return "" }

        return String(bytes: output.stdout, encoding: .utf8) ?? ""
    }
}
