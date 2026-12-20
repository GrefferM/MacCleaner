import Core
import Foundation
import Inventory

struct PackageFindings: Sendable {
    private struct Product {
        let receipts: [PackageReceipt]
        let leaves: [URL]
        let title: String
        let main: URL?
        let apps: [URL]
        let version: String
        let hasServices: Bool
    }

    private static let serviceFolders: Set<String> = ["LaunchDaemons", "LaunchAgents"]

    let files: any FileReading
    let home: URL
    var now = Date.now

    func collect(_ receipts: [PackageReceipt]) async throws -> [Finding] {
        let installed = AppBundles.all(files: files, home: home)
        let products = Dictionary(grouping: receipts, by: \.vendor)
            .sorted { $0.key < $1.key }
            .compactMap { product($0.value, installed: installed) }
        let sizes = try await files.sizes(of: products.flatMap(\.leaves), skippingUnreadable: true)

        return products.map { finding($0, size: $0.leaves.compactMap { sizes[$0] }.reduce(0, +)) }
    }

    private func product(_ receipts: [PackageReceipt], installed: [URL]) -> Product? {
        let found = receipts
            .flatMap { receipt in
                apps(of: receipt, installed: installed).map { (app: $0, weight: receipt.paths.count) }
            }
            .sorted { $0.weight > $1.weight }
        var seen: Set<[String]> = []
        let apps = found.map(\.app.app).filter { seen.insert($0.components).inserted }
        let moved = found.filter(\.app.isMoved).map(\.app.app)
        let leaves = receipts.flatMap(\.leaves).filter(files.exists) + moved

        guard !leaves.isEmpty else { return nil }

        let paths = receipts.flatMap(\.paths)
        let token = receipts[0].vendor.split(separator: ".").last.map(String.init)?.lowercased() ?? ""
        let main = leaves
            .filter { $0.deletingLastPathComponent().lastPathComponent == "bin" }
            .filter { matches($0.lastPathComponent.lowercased(), token) }
            .min { $0.lastPathComponent.count < $1.lastPathComponent.count }
        let owner = main.flatMap { main in receipts.first { $0.paths.contains(main) } } ?? receipts[0]

        return Product(
            receipts: receipts,
            leaves: leaves,
            title: main?.lastPathComponent ?? apps.first.map(AppBundles.name) ?? token,
            main: main ?? apps.first,
            apps: apps,
            version: [owner.version, owner.idVersion ?? ""].first { !$0.isEmpty && $0 != "0" } ?? "",
            hasServices: paths.contains(where: isService)
        )
    }

    private func apps(of receipt: PackageReceipt, installed: [URL]) -> [(app: URL, isMoved: Bool)] {
        ([receipt.root] + receipt.paths)
            .filter { $0.pathExtension == "app" && !isInsideApp($0) }
            .compactMap { app in
                if files.exists(app) {
                    return (app, false)
                }

                return installed
                    .filter { $0.lastPathComponent == app.lastPathComponent }
                    .max { shared($0, app) < shared($1, app) }
                    .map { ($0, true) }
            }
    }

    private func shared(_ lhs: URL, _ rhs: URL) -> Int {
        zip(lhs.components, rhs.components).prefix { $0 == $1 }.count
    }

    private func isInsideApp(_ url: URL) -> Bool {
        url.deletingLastPathComponent().components.contains { $0.hasSuffix(".app") }
    }

    private func isService(_ url: URL) -> Bool {
        Self.serviceFolders.contains(url.deletingLastPathComponent().lastPathComponent)
    }

    private func matches(_ name: String, _ token: String) -> Bool {
        !name.isEmpty && !token.isEmpty && (name.contains(token) || token.contains(name))
    }

    private func finding(_ product: Product, size: Int64) -> Finding {
        let installed = product.receipts.compactMap(\.installed).max()
        let opened = product.main.flatMap(files.lastOpened)
        let usage = opened.map { Fact(.installedFactLastOpened, $0.formatted(date: .long, time: .omitted)) }
        let ids = product.receipts.map(\.id).formatted(.list(type: .and))
        let app = product.apps.first

        return Finding(
            id: "installed.pkg.\(product.receipts[0].vendor)",
            scanner: .installed,
            group: String(localized: .installedPkgGroup),
            title: product.title,
            summary: String(localized: .installedPkgSummary(count: product.receipts.count)),
            subtitle: product.version.isEmpty ? nil : product.version,
            paths: product.main == app ? [app].compactMap(\.self) : [product.main, app].compactMap(\.self),
            size: size > 0 ? size : nil,
            source: .pkgInstaller,
            facts: [
                FactSection(
                    .installedFactsOrigin,
                    [
                        Fact(.installedFactSource, String(localized: .installedSourcePkg)),
                        Fact(.installedFactVersion, product.version),
                        Fact(.installedFactInstalled, installed?.formatted(date: .long, time: .omitted) ?? "—"),
                        Fact(.installedFactPackages, ids),
                    ]
                ),
                FactSection(.installedFactsUsage, [usage].compactMap(\.self)),
                FactSection.amount(size: size > 0 ? size : nil, reclaimable: nil),
            ],
            owner: app.map { appOwner($0) } ?? .tool(product.title),
            proposal: product.hasServices
                ? SafetyProposal(.risky, because: .installedPkgServicesSafety)
                : SafetyProposal(.review, because: .installedPkgSafety)
        )
    }

    private func appOwner(_ url: URL) -> Owner {
        let bundleID = AppBundles.info(of: url, files: files)?["CFBundleIdentifier"] as? String ?? ""

        return .apps([Owner.App(name: AppBundles.name(of: url), bundleID: bundleID)])
    }
}
