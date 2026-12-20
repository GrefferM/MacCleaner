import Core
import Foundation

public struct BrewCask: Sendable {
    public let url: URL
    public let versions: [URL]
    public let apps: [String]
    public let dependencies: [String]
    public let installed: Date?

    public var token: String { url.lastPathComponent }
    public var version: String { versions.last?.lastPathComponent ?? "" }

    static func read(_ url: URL, files: any FileReading) -> BrewCask? {
        let versions = Homebrew.children(url, files)

        guard !versions.isEmpty else { return nil }

        let receipt = Homebrew.receipt(url.appending(path: ".metadata/INSTALL_RECEIPT.json"), files)
        let artifacts = receipt?["uninstall_artifacts"] as? [[String: Any]] ?? []
        let dependencies = (receipt?["runtime_dependencies"] as? [String: Any])?["formula"] as? [String] ?? []

        return BrewCask(
            url: url,
            versions: versions,
            apps: artifacts.flatMap { $0["app"] as? [String] ?? [] },
            dependencies: dependencies,
            installed: Homebrew.date(receipt)
        )
    }
}
