import Core
import Foundation

public struct BrewCask: Sendable {
    public let url: URL
    public let versions: [URL]
    public let apps: [String]
    public let dependencies: [String]
    public let installed: Date?
    public let needsAdministrator: Bool

    private static let userArtifacts: Set<String> = [
        "app", "artifact", "bash_completion", "binary", "command_wrapper", "fish_completion", "font",
        "manpage", "suite", "zap", "zsh_completion",
    ]

    public var token: String { url.lastPathComponent }
    public var version: String { versions.last?.lastPathComponent ?? "" }

    static func read(_ url: URL, files: any FileReading) -> BrewCask? {
        let versions = files.children(of: url)

        guard !versions.isEmpty else { return nil }

        let receipt = Homebrew.receipt(url.appending(path: ".metadata/INSTALL_RECEIPT.json"), files)
        let artifacts = receipt?["uninstall_artifacts"] as? [[String: Any]] ?? []
        let dependencies = (receipt?["runtime_dependencies"] as? [String: Any])?["formula"] as? [String] ?? []

        return BrewCask(
            url: url,
            versions: versions,
            apps: artifacts.flatMap { $0["app"] as? [String] ?? [] },
            dependencies: dependencies,
            installed: Homebrew.date(receipt),
            needsAdministrator: artifacts.isEmpty || !Set(artifacts.flatMap(\.keys)).isSubset(of: userArtifacts)
        )
    }
}
