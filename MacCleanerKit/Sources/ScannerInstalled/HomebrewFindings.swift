import Core
import Foundation
import Inventory

struct HomebrewFindings: Sendable {
    let files: any FileReading
    let home: URL
    var now = Date.now

    private var staleSince: Date { Staleness.since(now) }

    func collect(_ brew: Homebrew) async throws -> [Finding] {
        let apps = Dictionary(uniqueKeysWithValues: brew.casks.map { ($0.token, apps(of: $0)) })
        let urls = brew.formulas.flatMap(\.versions) + brew.casks.flatMap(\.versions) + apps.values.flatMap(\.self)
        let sizes = try await files.sizes(of: urls)

        let formulas = brew.formulas
            .map { formula($0, role: role(of: $0, in: brew), sizes: sizes) }
            .sorted { ($0.rank, -($0.finding.size ?? 0)) < ($1.rank, -($1.finding.size ?? 0)) }

        let casks = brew.casks
            .map { cask($0, apps: apps[$0.token] ?? [], sizes: sizes) }
            .sorted { ($0.size ?? 0) > ($1.size ?? 0) }

        let requested = formulas.filter { $0.rank == 0 }.map(\.finding)
        let dependencies = formulas.filter { $0.rank > 0 }.map(\.finding)

        return requested + casks + dependencies
    }

    private func role(of formula: BrewFormula, in brew: Homebrew) -> PackageRole {
        formula.isOnRequest ? .requested : .of(isRequested: false, users: brew.users(of: formula))
    }

    private func formula(
        _ formula: BrewFormula,
        role: PackageRole,
        sizes: [URL: Int64]
    ) -> (rank: Int, finding: Finding) {
        let size = formula.versions.compactMap { sizes[$0] }.reduce(0, +)
        let old = formula.oldVersions.compactMap { sizes[$0] }.reduce(0, +)
        let opened = role.isRequested ? lastOpened(formula) : nil
        let isStale = opened.map { $0 < staleSince } ?? false
        let reclaimable = role.isOrphan || isStale ? size : old
        let how = [Fact(.installedFactHow, String(localized: role.how))]
        let group: LocalizedStringResource = role.isRequested
            ? .installedBrewGroupRequested
            : .installedBrewGroupDependencies
        let usage = role.isRequested
            ? opened.map { Fact(.installedFactLastOpened, $0.formatted(date: .long, time: .omitted)) }
            : Fact(.installedFactRequiredBy, role.users)

        let finding = Finding(
            id: "installed.brew.\(formula.url.path(percentEncoded: false))",
            scanner: .installed,
            group: String(localized: group),
            title: formula.name,
            summary: String(localized: Self.summary(role)),
            subtitle: subtitle(formula.version, old: formula.oldVersions.count),
            paths: [formula.url],
            size: size > 0 ? size : nil,
            reclaimable: reclaimable > 0 ? reclaimable : nil,
            source: .homebrew,
            facts: [
                origin(formula.version, installed: formula.installed, how: how),
                FactSection(.installedFactsUsage, [usage].compactMap(\.self)),
                FactSection.amount(size: size > 0 ? size : nil, reclaimable: reclaimable > 0 ? reclaimable : nil),
            ],
            flags: isStale ? [.unused] : [],
            owner: .tool(formula.name),
            removal: .command(
                ToolPackage(name: formula.name, folder: formula.url).map {
                    .brewFormula($0, prefix: Self.prefix(formula.url), isMultiVersion: formula.versions.count > 1)
                },
                installedIn: files
            ),
            proposal: Self.proposal(role)
        )

        return (role.rank, finding)
    }

    private func cask(_ cask: BrewCask, apps: [URL], sizes: [URL: Int64]) -> Finding {
        let size = (cask.versions + apps).compactMap { sizes[$0] }.reduce(0, +)
        let app = apps.first
        let used = app.flatMap(files.lastUsed)
        let isStale = app != nil && (used.map { $0 < staleSince } ?? true)
        let info = app.flatMap { AppBundles.info(of: $0, files: files) }
        let bundleID = info?["CFBundleIdentifier"] as? String
        let program = app.map { [Fact(.installedFactProgram, $0.tildePath(home: home))] } ?? []
        let usedText = used?.formatted(date: .long, time: .omitted) ?? String(localized: .installedUnknown)
        let usage = app.map { _ in Fact(.installedFactLastUsed, usedText) }

        return Finding(
            id: "installed.cask.\(cask.url.path(percentEncoded: false))",
            scanner: .installed,
            group: String(localized: .installedBrewGroupCasks),
            title: app.map(AppBundles.name) ?? cask.token,
            summary: String(localized: .installedBrewSummaryCask(token: cask.token)),
            subtitle: cask.version,
            paths: [cask.url] + apps,
            size: size > 0 ? size : nil,
            reclaimable: isStale && size > 0 ? size : nil,
            source: .homebrew,
            facts: [
                origin(cask.version, installed: cask.installed, how: program),
                FactSection(.installedFactsUsage, [usage].compactMap(\.self)),
                FactSection.amount(size: size > 0 ? size : nil, reclaimable: isStale && size > 0 ? size : nil),
            ],
            flags: isStale ? [.unused] : [],
            owner: app.map { .apps([Owner.App(name: AppBundles.name(of: $0), bundleID: bundleID ?? "")]) }
                ?? .tool(cask.token),
            removal: removal(cask),
            proposal: SafetyProposal(.review, because: .installedBrewCaskSafety)
        )
    }

    private func removal(_ cask: BrewCask) -> Removal {
        guard !cask.needsAdministrator else {
            return .blocked(String(localized: .installedBrewCaskAdministrator(token: cask.token)))
        }

        let package = ToolPackage(name: cask.token, folder: cask.url)

        return .command(package.map { .brewCask($0, prefix: Self.prefix(cask.url)) }, installedIn: files)
    }

    private static func prefix(_ url: URL) -> URL {
        url.deletingLastPathComponent().deletingLastPathComponent()
    }

    private static func summary(_ role: PackageRole) -> LocalizedStringResource {
        switch role {
        case .requested: .installedBrewSummaryRequested
        case .orphan: .installedBrewSummaryOrphan
        case .dependency: .installedBrewSummaryDependency
        }
    }

    private static func proposal(_ role: PackageRole) -> SafetyProposal {
        switch role {
        case .requested: SafetyProposal(.review, because: .installedBrewRequestedSafety)
        case .orphan: SafetyProposal(.safe, because: .installedBrewOrphanSafety)
        case .dependency: SafetyProposal(.protected, because: .installedBrewDependencySafety(formulas: role.users))
        }
    }

    private func origin(_ version: String, installed: Date?, how: [Fact]) -> FactSection {
        FactSection(
            .installedFactsOrigin,
            [
                Fact(.installedFactSource, String(localized: .installedSourceHomebrew)),
                Fact(.installedFactVersion, version),
                Fact(.installedFactInstalled, installed?.formatted(date: .long, time: .omitted) ?? "—"),
            ] + how
        )
    }

    private func subtitle(_ version: String, old: Int) -> String {
        old > 0 ? String(localized: .installedSubtitleOldVersions(version: version, count: old)) : version
    }

    private func lastOpened(_ formula: BrewFormula) -> Date? {
        guard let current = formula.versions.last else { return nil }

        return ((try? files.contents(of: current.appending(path: "bin"))) ?? []).compactMap(files.lastOpened).max()
    }

    private func apps(of cask: BrewCask) -> [URL] {
        cask.apps.compactMap { name in
            [URL(filePath: "/Applications"), home.appending(path: "Applications")]
                .map { $0.appending(path: name) }
                .first(where: files.exists)
        }
    }
}
