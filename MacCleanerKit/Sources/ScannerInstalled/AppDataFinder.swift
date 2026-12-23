import Core
import Foundation
import Inventory

struct AppDataFinder: Sendable {
    private struct Entry {
        let url: URL
        let place: String
        let identifier: String?
        let vendor: String?

        var name: String { url.lastPathComponent }
    }

    private static let rebuilt: Set<String> = ["Caches", "Logs", "Saved Application State"]
    private static let vendorPlaces: Set<String> = ["Application Support", "Caches", "Logs"]
    private static let namedPlaces = vendorPlaces.union(["Preferences"])

    private static let places = LibraryPlace.all + [
        LibraryPlace(folder: "Caches", suffixes: []),
        LibraryPlace(folder: "Logs", suffixes: []),
        LibraryPlace(folder: "LaunchAgents", suffixes: ["plist"]),
    ]

    let files: any FileReading
    let home: URL

    func collect(for apps: [URL]) async throws -> [URL: [AttachedItem]] {
        let identities = apps.compactMap { AppIdentity($0, files: files) }
        let entries = entries(vendors: Set(identities.map(\.vendor)))
        let links = links()
        let linked = Set(links.map(\.url))

        var places: [URL: String] = [:]
        var found: [URL: [URL]] = [:]

        for app in identities {
            let others = identities.filter { $0.url != app.url }

            for entry in entries where owns(app, entry) {
                guard !others.contains(where: { claims($0, over: app, entry: entry) }) else { continue }

                found[app.url, default: []].append(entry.url)
                places[entry.url] = entry.place
            }

            for link in links where link.target.isInside(app.url) {
                found[app.url, default: []].append(link.url)
                places[link.url] = String(localized: .installedAppLink)
            }
        }

        let folders = Dictionary(uniqueKeysWithValues: identities.compactMap { app in
            AppFolder(files: files, home: home).enclosing(app.url).map { (app.url, folder($0)) }
        })
        let sizes = try await files.sizes(of: Array(places.keys), skippingUnreadable: true)

        let items = found.mapValues { urls in
            urls
                .map { url in
                    attachment(url, place: places[url] ?? "", size: sizes[url] ?? 0, isLink: linked.contains(url))
                }
                .sorted { ($0.size, $1.url.path) > ($1.size, $0.url.path) }
        }

        return items.merging(folders.mapValues { [$0] }, uniquingKeysWith: +)
    }

    private func entries(vendors: Set<String>) -> [Entry] {
        Self.places.flatMap { place in
            files.children(of: home.appending(path: "Library/\(place.folder)")).flatMap { url -> [Entry] in
                let name = url.lastPathComponent.lowercased()
                let entry = Entry(url: url, place: place.folder, identifier: place.identifier(of: url), vendor: nil)

                guard Self.vendorPlaces.contains(place.folder), vendors.contains(name) else { return [entry] }

                return [entry] + files.children(of: url).map {
                    Entry(url: $0, place: place.folder, identifier: nil, vendor: name)
                }
            }
        }
    }

    private func links() -> [(url: URL, target: URL)] {
        let commands = CommandPlaces.all(files: files, home: home).flatMap { files.children(of: $0) }

        return (AppBundles.all(files: files, home: home) + commands).compactMap { url in
            let target = files.resolved(url)

            return target.components == url.components ? nil : (url, target)
        }
    }

    private func owns(_ app: AppIdentity, _ entry: Entry) -> Bool {
        if let vendor = entry.vendor { return app.vendor == vendor && app.ownsVersioned(name: entry.name) }

        if let identifier = entry.identifier, app.owns(identifier: identifier) { return true }

        return Self.namedPlaces.contains(entry.place) && app.owns(name: entry.name) && !isVendorFolder(entry, of: app)
    }

    private func isVendorFolder(_ entry: Entry, of app: AppIdentity) -> Bool {
        files.children(of: entry.url).contains { app.ownsVersioned(name: $0.lastPathComponent) }
    }

    private func claims(_ other: AppIdentity, over app: AppIdentity, entry: Entry) -> Bool {
        guard owns(other, entry) else { return false }

        let isExact = entry.identifier.map(app.owns(identifier:)) == true

        return !isExact || other.bundleID.count >= app.bundleID.count
    }

    private func folder(_ url: URL) -> AttachedItem {
        AttachedItem(url: url, place: String(localized: .installedAppFolder), size: 0, safety: .safe, reason: "")
    }

    private func attachment(_ url: URL, place: String, size: Int64, isLink: Bool) -> AttachedItem {
        let isRebuilt = isLink || Self.rebuilt.contains(place)

        return AttachedItem(
            url: url,
            place: place,
            size: size,
            safety: isRebuilt ? .safe : .review,
            reason: isRebuilt ? "" : String(localized: .installedAppDataSafety)
        )
    }
}
