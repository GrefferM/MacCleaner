import Core
import Foundation

enum OwnerSources {
    private static let toolRoots = [
        "/opt/homebrew/bin", "/usr/local/bin", "/usr/local/go/bin",
        "/opt/homebrew/Cellar", "/opt/homebrew/Caskroom", "/usr/local/Cellar", "/usr/local/Caskroom",
        "/opt/homebrew/lib/node_modules", "/usr/local/lib/node_modules",
    ]

    private static let homeToolRoots = [".local/bin", "go/bin", ".cargo/bin", ".bun/bin"]
    private static let systemToolRoots = ["/usr/bin", "/usr/sbin"]

    private static let componentRoots = [
        "/usr/bin", "/usr/sbin", "/usr/libexec",
        "/System/Library/CoreServices", "/System/Library/Frameworks", "/System/Library/PrivateFrameworks",
    ]

    private static let launchdRoots = ["/System/Library/LaunchDaemons", "/System/Library/LaunchAgents"]
    private static let bundleExtensions: Set<String> = ["app", "framework", "bundle"]
    private static let minimumSystemToken = 3

    static func apps(files: any FileReading, home: URL) -> [InstalledApp] {
        AppBundles.all(files: files, home: home).compactMap { app(at: $0, files: files) }
    }

    static func tools(files: any FileReading, home: URL) -> [String: String] {
        tools(in: toolRoots.map { URL(filePath: $0) } + homeToolRoots.map { home.appending(path: $0) }, files: files)
    }

    static func systemTools(files: any FileReading) -> [String: String] {
        tools(in: systemToolRoots.map { URL(filePath: $0) }, files: files).filter { $0.key.count >= minimumSystemToken }
    }

    static func components(files: any FileReading) -> [String: String] {
        let listed = componentRoots.flatMap { (try? files.contents(of: URL(filePath: $0))) ?? [] }

        let launched = launchdRoots.flatMap { root in
            ((try? files.contents(of: URL(filePath: root))) ?? []).compactMap { program(in: $0, files: files) }
        }

        return (listed + launched).reduce(into: [:]) { components, url in
            let isBundle = bundleExtensions.contains(url.pathExtension)
            let name = isBundle ? url.deletingPathExtension().lastPathComponent : url.lastPathComponent

            if components[name] == nil {
                components[name] = url.path(percentEncoded: false)
            }
        }
    }

    private static func program(in plist: URL, files: any FileReading) -> URL? {
        guard let data = try? files.data(at: plist),
            let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let path = info["Program"] as? String ?? (info["ProgramArguments"] as? [String])?.first
        else { return nil }

        return URL(filePath: path)
    }

    private static func app(at url: URL, files: any FileReading) -> InstalledApp? {
        let plist = url.appending(path: "Contents/Info.plist")

        guard let data = try? files.data(at: plist),
            let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let bundleID = info["CFBundleIdentifier"] as? String
        else { return nil }

        return InstalledApp(name: url.deletingPathExtension().lastPathComponent, bundleID: bundleID)
    }

    private static func tools(in roots: [URL], files: any FileReading) -> [String: String] {
        roots.reduce(into: [:]) { tools, root in
            let names = ((try? files.contents(of: root)) ?? []).map { $0.lastPathComponent.lowercased() }
            let location = root.path(percentEncoded: false)

            for name in names {
                for key in [name, stripped(name)] where key.count >= OwnerIndex.minimumToken && tools[key] == nil {
                    tools[key] = location
                }
            }
        }
    }

    private static func stripped(_ name: String) -> String {
        String(name.reversed().drop { $0.isNumber || $0 == "." }.reversed())
    }
}
