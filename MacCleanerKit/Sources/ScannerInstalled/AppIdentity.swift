import Core
import Foundation
import Inventory

struct AppIdentity {
    private static let minimumName = 3

    let url: URL
    let bundleID: String
    let names: Set<String>

    init?(_ url: URL, files: any FileReading) {
        guard let info = AppBundles.info(of: url, files: files),
            let id = info["CFBundleIdentifier"] as? String
        else { return nil }

        let keys = ["CFBundleName", "CFBundleDisplayName"].compactMap { info[$0] as? String }

        self.url = url
        bundleID = id.lowercased()
        names = Set(([AppBundles.name(of: url)] + keys).map { $0.lowercased() }.filter { $0.count >= Self.minimumName })
    }

    var vendor: String { BundleIdentifier.organization(bundleID) }

    func owns(identifier: String) -> Bool {
        let identifier = identifier.lowercased()

        return identifier == bundleID || identifier.hasPrefix(bundleID + ".")
    }

    func owns(name: String) -> Bool { names.contains(name.lowercased()) }

    func ownsVersioned(name: String) -> Bool {
        owns(name: name.replacing(#/[0-9.]+$/#, with: ""))
    }
}
