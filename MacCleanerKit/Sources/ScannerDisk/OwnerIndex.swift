import Core
import Foundation

struct OwnerIndex: Sendable {
    private static let appRoots = ["/Applications"]
    private static let homeAppRoots = ["Applications"]

    private static let toolRoots = [
        "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/usr/local/go/bin",
        "/opt/homebrew/Cellar", "/opt/homebrew/Caskroom", "/usr/local/Cellar", "/usr/local/Caskroom",
        "/opt/homebrew/lib/node_modules", "/usr/local/lib/node_modules",
    ]

    private static let homeToolRoots = [".local/bin", "go/bin", ".cargo/bin", ".bun/bin"]

    private static let genericVendorParts: Set<String> = [
        "app", "apps", "mac", "macos", "osx", "client", "desktop", "helper",
    ]

    private static let systemPrefix = "com.apple."
    private static let minimumAffix = 4
    private static let minimumToken = 2

    let apps: [InstalledApp]
    let tools: [String: String]

    init(apps: [InstalledApp], tools: [String: String]) {
        self.apps = apps
        self.tools = tools
    }

    init(files: any FileReading, home: URL) {
        let appRoots = Self.appRoots.map { URL(filePath: $0) } + Self.homeAppRoots.map { home.appending(path: $0) }
        let toolRoots = Self.toolRoots.map { URL(filePath: $0) } + Self.homeToolRoots.map { home.appending(path: $0) }

        apps = appRoots.flatMap { Self.apps(in: $0, files: files) }
        tools = Self.tools(in: toolRoots, files: files)
    }

    func owner(of name: String) -> CacheOwner {
        let lower = name.lowercased()

        guard !lower.hasPrefix(Self.systemPrefix) else { return .system }

        let exact = apps.filter { lower == $0.bundleID.lowercased() || lower.hasPrefix($0.bundleID.lowercased() + ".") }

        if !exact.isEmpty {
            return .apps(exact, .bundleID)
        }

        let tokens = Self.tokens(name)
        let isBundleShaped = Self.isBundleShaped(name)

        if !isBundleShaped, let match = appMatch(name, tokens: tokens) {
            return match
        }

        if let tool = toolMatch(name, tokens: tokens) {
            return tool
        }

        return isBundleShaped ? .missingApp(bundleID: name) : .unknown
    }

    private func appMatch(_ name: String, tokens: [String]) -> CacheOwner? {
        let flat = Self.flatten(name)
        let named = apps.filter { Self.isAffix(flat, Self.flatten($0.name)) }

        if !named.isEmpty {
            return .apps(named, .name)
        }

        let vendors = apps.filter { !Self.vendorParts($0.bundleID).isDisjoint(with: tokens) }

        return vendors.isEmpty ? nil : .apps(vendors, .vendor)
    }

    private func toolMatch(_ name: String, tokens: [String]) -> CacheOwner? {
        let flat = Self.flatten(name)

        if let token = tokens.first(where: { tools[$0] != nil }), let location = tools[token] {
            return .tool(name: token, location: location, isExact: true)
        }

        let affix = tools.keys
            .filter { $0.count >= Self.minimumAffix && (flat.hasPrefix($0) || flat.hasSuffix($0)) }
            .max { ($0.count, $1) < ($1.count, $0) }

        guard let affix, let location = tools[affix] else { return nil }

        return .tool(name: affix, location: location, isExact: false)
    }

    private static func apps(in root: URL, files: any FileReading) -> [InstalledApp] {
        let entries = (try? files.contents(of: root)) ?? []

        return entries.flatMap { entry in
            guard entry.pathExtension != "app" else { return app(at: entry, files: files).map { [$0] } ?? [] }

            let nested = (try? files.contents(of: entry)) ?? []

            return nested.filter { $0.pathExtension == "app" }.compactMap { app(at: $0, files: files) }
        }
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
                for key in [name, stripped(name)] where key.count >= minimumToken && tools[key] == nil {
                    tools[key] = location
                }
            }
        }
    }

    private static func stripped(_ name: String) -> String {
        String(name.reversed().drop { $0.isNumber || $0 == "." }.reversed())
    }

    private static func flatten(_ name: String) -> String {
        name.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    private static func isAffix(_ lhs: String, _ rhs: String) -> Bool {
        let shorter = min(lhs.count, rhs.count)

        return shorter >= minimumAffix && (lhs.hasPrefix(rhs) || rhs.hasPrefix(lhs))
    }

    private static func isBundleShaped(_ name: String) -> Bool {
        let parts = name.split(separator: ".")

        return parts.count >= 3 && parts.allSatisfy { !$0.isEmpty && !$0.contains(" ") }
    }

    private static func vendorParts(_ bundleID: String) -> Set<String> {
        let parts = bundleID.lowercased().split(separator: ".").dropFirst().map(String.init)

        let distinctive = parts.filter { $0.count >= minimumAffix && $0.contains(where: \.isLetter) }

        return Set(distinctive.filter { !genericVendorParts.contains($0) })
    }

    private static func tokens(_ name: String) -> [String] {
        var words: [String] = []
        var current = ""
        var previous: Character?

        for character in name {
            guard character.isLetter || character.isNumber else {
                words.append(current)
                current = ""
                previous = nil

                continue
            }

            if character.isUppercase, let previous, previous.isLowercase {
                words.append(current)
                current = ""
            }

            current.append(character)
            previous = character
        }

        words.append(current)

        let parts = name.split { !$0.isLetter && !$0.isNumber }.map(String.init)

        return (parts + words).map { $0.lowercased() }.filter { $0.count >= minimumToken }
    }
}
