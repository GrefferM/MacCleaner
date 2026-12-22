import Core
import Foundation
import Inventory

struct NpmFindings: Sendable {
    private struct Package {
        let url: URL
        let name: String
        let version: String
        let prefix: URL
    }

    private static let bundledWithin: TimeInterval = 600

    let files: any FileReading
    let home: URL

    func collect() async throws -> [Finding] {
        let nvm = files.children(of: home.appending(path: ".nvm/versions/node"))
        let packages = (Homebrew.prefixes + nvm).flatMap(packages)
        let sizes = try await files.sizes(of: packages.map(\.url))

        return packages.map { finding($0, size: sizes[$0.url]) }
    }

    private func packages(in prefix: URL) -> [Package] {
        let modules = prefix.appending(path: "lib/node_modules")
        let node = files.created(prefix.appending(path: "bin/node"))

        return files.children(of: modules)
            .flatMap { $0.lastPathComponent.hasPrefix("@") ? files.children(of: $0) : [$0] }
            .filter { !isBundled($0, node: node) }
            .compactMap { package($0, prefix: prefix) }
    }

    private func isBundled(_ url: URL, node: Date?) -> Bool {
        guard let node, let created = files.created(url) else { return false }

        return abs(created.timeIntervalSince(node)) < Self.bundledWithin
    }

    private func package(_ url: URL, prefix: URL) -> Package? {
        guard let data = try? files.data(at: url.appending(path: "package.json")),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }

        return Package(
            url: url,
            name: json["name"] as? String ?? url.lastPathComponent,
            version: json["version"] as? String ?? "",
            prefix: prefix
        )
    }

    private func removal(_ package: Package) -> Removal {
        let scope = package.url.deletingLastPathComponent().lastPathComponent
        let folder = package.url.lastPathComponent
        let name = scope.hasPrefix("@") ? "\(scope)/\(folder)" : folder

        return .command(
            ToolPackage(name: name, folder: package.url).map { .npmPackage($0, prefix: package.prefix) },
            installedIn: files
        )
    }

    private func finding(_ package: Package, size: Int64?) -> Finding {
        Finding(
            id: "installed.npm.\(package.url.path(percentEncoded: false))",
            scanner: .installed,
            group: String(localized: .installedNpmGroup(place: package.prefix.tildePath(home: home))),
            title: package.name,
            summary: String(localized: .installedNpmSummary),
            subtitle: package.version,
            paths: [package.url],
            size: size,
            source: .npm,
            facts: [
                FactSection(
                    .installedFactsOrigin,
                    [
                        Fact(.installedFactSource, String(localized: .installedSourceNpm)),
                        Fact(.installedFactVersion, package.version),
                    ]
                ),
                FactSection.amount(size: size, reclaimable: nil),
            ],
            owner: .tool(package.name),
            removal: removal(package),
            proposal: SafetyProposal(.review, because: .installedNpmSafety)
        )
    }
}
