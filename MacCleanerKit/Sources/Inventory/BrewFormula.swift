import Core
import Foundation

public struct BrewFormula: Sendable {
    public let url: URL
    public let versions: [URL]
    public let isOnRequest: Bool
    public let dependencies: [String]
    public let installed: Date?

    public var name: String { url.lastPathComponent }
    public var cellar: URL { url.deletingLastPathComponent() }
    public var version: String { versions.last?.lastPathComponent ?? "" }
    public var oldVersions: [URL] { Array(versions.dropLast()) }

    static func read(_ url: URL, files: any FileReading) -> BrewFormula? {
        let versions = Homebrew.children(url, files)
            .map { ($0, Homebrew.receipt($0.appending(path: "INSTALL_RECEIPT.json"), files)) }
            .sorted { (Homebrew.date($0.1) ?? .distantPast) < (Homebrew.date($1.1) ?? .distantPast) }

        guard let latest = versions.last else { return nil }

        let receipt = latest.1
        let dependencies = (receipt?["runtime_dependencies"] as? [[String: Any]] ?? [])
            .compactMap { $0["full_name"] as? String }
            .map { String($0.split(separator: "/").last ?? "") }

        return BrewFormula(
            url: url,
            versions: versions.map(\.0),
            isOnRequest: receipt?["installed_on_request"] as? Bool ?? true,
            dependencies: dependencies,
            installed: Homebrew.date(receipt)
        )
    }
}
