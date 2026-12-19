import Core
import Foundation

struct OwnerIndex: Sendable {
    private static let genericVendorParts: Set<String> = [
        "app", "apps", "mac", "macos", "osx", "client", "desktop", "helper",
    ]

    private static let systemPrefix = "com.apple."
    private static let minimumAffix = 4
    static let minimumToken = 2

    let apps: [InstalledApp]
    let tools: [String: String]
    let systemTools: [String: String]
    let components: [String: String]

    init(files: any FileReading, home: URL) {
        apps = OwnerSources.apps(files: files, home: home)
        tools = OwnerSources.tools(files: files, home: home)
        systemTools = OwnerSources.systemTools(files: files)
        components = OwnerSources.components(files: files)
    }

    func owner(of name: String) -> CacheOwner {
        let lower = name.lowercased()

        guard !lower.hasPrefix(Self.systemPrefix) else { return .system }

        let exact = apps.filter { lower == $0.bundleID.lowercased() || lower.hasPrefix($0.bundleID.lowercased() + ".") }

        if !exact.isEmpty {
            return .apps(exact, .bundleID)
        }

        if tools[lower] == nil, let path = components[name] {
            return .macOS(name: name, path: path)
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
            return .tool(name: token, location: location, match: .exact)
        }

        if let part = Self.parts(name).first(where: { systemTools[$0] != nil }), let location = systemTools[part] {
            return .tool(name: part, location: location, match: .system)
        }

        let affix = tools.keys
            .filter { $0.count >= Self.minimumAffix && (flat.hasPrefix($0) || flat.hasSuffix($0)) }
            .max { ($0.count, $1) < ($1.count, $0) }

        guard let affix, let location = tools[affix] else { return nil }

        return .tool(name: affix, location: location, match: .similar)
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

        return (parts(name) + words.map { $0.lowercased() }).filter { $0.count >= minimumToken }
    }

    private static func parts(_ name: String) -> [String] {
        name.split { !$0.isLetter && !$0.isNumber }.map { $0.lowercased() }
    }
}
