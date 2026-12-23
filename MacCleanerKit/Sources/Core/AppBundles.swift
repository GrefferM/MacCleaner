import Foundation

public enum AppBundles {
    public static func all(files: any FileReading, home: URL) -> [URL] {
        [URL(filePath: "/Applications"), home.appending(path: "Applications")].flatMap { root in
            ((try? files.contents(of: root)) ?? []).flatMap { entry in
                entry.pathExtension == "app"
                    ? [entry]
                    : ((try? files.contents(of: entry)) ?? []).filter { $0.pathExtension == "app" }
            }
        }
    }

    public static func info(of app: URL, files: any FileReading) -> [String: Any]? {
        guard let data = try? files.data(at: app.appending(path: "Contents/Info.plist")) else { return nil }

        return try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
    }

    public static func identifier(of app: URL, files: any FileReading) -> String? {
        info(of: app, files: files)?["CFBundleIdentifier"] as? String
    }

    public static func name(of app: URL) -> String {
        app.deletingPathExtension().lastPathComponent
    }

    public static func enclosing(_ url: URL) -> URL? {
        let parts = url.components

        guard let index = parts.firstIndex(where: { $0.hasSuffix(".app") }) else { return nil }

        return URL(filePath: NSString.path(withComponents: Array(parts[...index])))
    }
}
