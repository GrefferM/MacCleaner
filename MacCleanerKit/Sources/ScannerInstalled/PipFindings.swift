import Core
import Foundation
import Inventory

struct PipFindings: Sendable {
    private struct Environment {
        let sitePackages: URL
        let version: String
        let place: LocalizedStringResource
        let pythons: [URL]
        var isUser = false
    }

    let files: any FileReading
    let home: URL

    func collect() -> [Finding] {
        environments().flatMap(findings)
    }

    private func environments() -> [Environment] {
        let user = files.children(of: home.appending(path: "Library/Python")).map {
            Environment(
                sitePackages: $0.appending(path: "lib/python/site-packages"),
                version: $0.lastPathComponent,
                place: .installedPipPlaceUser,
                pythons: Self.pythons($0.lastPathComponent),
                isUser: true
            )
        }

        let framework = files.children(of: URL(filePath: "/Library/Frameworks/Python.framework/Versions"))
            .filter { $0.lastPathComponent != "Current" }
            .flatMap { sites(in: $0, version: $0.lastPathComponent, place: .installedPipPlaceFramework) }

        let homebrew = Homebrew.prefixes.flatMap { prefix in
            files.children(of: prefix.appending(path: "lib"))
                .filter { $0.lastPathComponent.hasPrefix("python3") }
                .map {
                    Environment(
                        sitePackages: $0.appending(path: "site-packages"),
                        version: String($0.lastPathComponent.dropFirst("python".count)),
                        place: .installedPipPlaceHomebrew,
                        pythons: [prefix.appending(path: "bin/\($0.lastPathComponent)")]
                    )
                }
        }

        let uvPythons = UvPythons.all(files: files, home: home).flatMap { python in
            sites(in: python.url, version: python.version, place: .installedPipPlaceUv)
        }

        return user + framework + homebrew + uvPythons
    }

    private func sites(in root: URL, version: String, place: LocalizedStringResource) -> [Environment] {
        files.children(of: root.appending(path: "lib"))
            .filter { $0.lastPathComponent.hasPrefix("python") }
            .map {
                Environment(
                    sitePackages: $0.appending(path: "site-packages"),
                    version: version,
                    place: place,
                    pythons: [root.appending(path: "bin/\($0.lastPathComponent)")]
                )
            }
    }

    private static func pythons(_ version: String) -> [URL] {
        [
            "/Library/Frameworks/Python.framework/Versions/\(version)/bin",
            "/opt/homebrew/bin",
            "/usr/local/bin",
            "/Library/Developer/CommandLineTools/Library/Frameworks/Python3.framework/Versions/\(version)/bin",
            "/Applications/Xcode.app/Contents/Developer/Library/Frameworks/Python3.framework/Versions/\(version)/bin",
        ]
        .map { URL(filePath: $0).appending(path: "python\(version)") }
    }

    private func findings(_ environment: Environment) -> [Finding] {
        let packages = files.children(of: environment.sitePackages)
            .compactMap { PipPackage.read($0, files: files) }
            .filter { !$0.isInstaller }
        let byKey = Dictionary(packages.map { ($0.key, $0) }) { first, _ in first }
        let group = String(localized: .installedPipGroup(
            version: environment.version,
            place: String(localized: environment.place)
        ))

        var users: [String: [String]] = [:]

        for package in packages where package.isRequested {
            for key in closure(of: package, in: byKey) {
                users[key, default: []].append(package.name)
            }
        }

        return packages.map { package in
            let role = PackageRole.of(isRequested: package.isRequested, users: users[package.key] ?? [])

            return finding(package, role: role, group: group, in: environment)
        }
    }

    private func closure(of package: PipPackage, in packages: [String: PipPackage]) -> Set<String> {
        var seen: Set<String> = []
        var pending = package.requires

        while let key = pending.popLast() {
            guard key != package.key, seen.insert(key).inserted else { continue }

            pending += packages[key]?.requires ?? []
        }

        return seen
    }

    private func finding(
        _ package: PipPackage,
        role: PackageRole,
        group: String,
        in environment: Environment
    ) -> Finding {
        let size = package.size > 0 ? package.size : nil
        let reclaimable = role.isOrphan ? size : nil
        let usage = role.isRequested ? [] : [Fact(.installedFactRequiredBy, role.users)]
        let summary: LocalizedStringResource = role.isRequested
            ? .installedPipSummaryRequested
            : .installedPipSummaryDependency

        return Finding(
            id: "installed.pip.\(package.url.path(percentEncoded: false))",
            scanner: .installed,
            group: group,
            title: package.name,
            summary: String(localized: summary),
            subtitle: package.version,
            paths: [package.url],
            size: size,
            reclaimable: reclaimable,
            source: .pip,
            facts: [
                FactSection(
                    .installedFactsOrigin,
                    [
                        Fact(.installedFactSource, String(localized: .installedSourcePip)),
                        Fact(.installedFactVersion, package.version),
                        Fact(.installedFactHow, String(localized: role.how)),
                    ]
                ),
                FactSection(.installedFactsUsage, usage),
                FactSection.amount(size: size, reclaimable: reclaimable),
            ],
            owner: .tool(package.name),
            removal: .command(
                ToolPackage(name: package.name, folder: package.url).map {
                    .pipPackage($0, pythons: environment.pythons, isUser: environment.isUser)
                },
                installedIn: files
            ),
            proposal: proposal(role)
        )
    }

    private func proposal(_ role: PackageRole) -> SafetyProposal {
        switch role {
        case .requested: SafetyProposal(.review, because: .installedPipRequestedSafety)
        case .orphan: SafetyProposal(.review, because: .installedPipOrphanSafety)
        case .dependency: SafetyProposal(.protected, because: .installedPipDependencySafety(packages: role.users))
        }
    }
}
