import Core
import Foundation

struct JetBrainsApp: Sendable {
    let name: String
    let bundleID: String
    let dataDirectory: String
    let version: String

    var product: String { JetBrainsApps.product(of: dataDirectory) ?? dataDirectory }
}

enum JetBrainsApps {
    static func installed(files: any FileReading, home: URL) -> [JetBrainsApp] {
        AppBundles.all(files: files, home: home).compactMap { app(at: $0, files: files) }
    }

    static func product(of directory: String) -> String? {
        guard let match = directory.wholeMatch(of: /([A-Za-z]+)(\d{4}\.\d+)/) else { return nil }

        return String(match.1)
    }

    static func version(of directory: String) -> String? {
        directory.wholeMatch(of: /[A-Za-z]+(\d{4}\.\d+)/).map { String($0.1) }
    }

    private static func app(at url: URL, files: any FileReading) -> JetBrainsApp? {
        let contents = url.appending(path: "Contents")

        guard let product = try? files.data(at: contents.appending(path: "Resources/product-info.json")),
            let info = try? JSONSerialization.jsonObject(with: product) as? [String: Any],
            let directory = info["dataDirectoryName"] as? String
        else { return nil }

        let plist = (try? files.data(at: contents.appending(path: "Info.plist")))
            .flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) as? [String: Any] }

        return JetBrainsApp(
            name: url.deletingPathExtension().lastPathComponent,
            bundleID: plist?["CFBundleIdentifier"] as? String ?? "",
            dataDirectory: directory,
            version: info["version"] as? String ?? version(of: directory) ?? ""
        )
    }
}
