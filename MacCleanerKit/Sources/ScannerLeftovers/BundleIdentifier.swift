import Foundation

enum BundleIdentifier {
    private static let applePrefix = "com.apple."
    private static let groupPrefixes = ["group.", "groups.", "systemgroup."]
    private static let shortPrefix = 3

    static func normalized(_ name: String) -> String? {
        let withoutTeam = name.replacing(#/^[A-Z0-9]{10}\./#, with: "")

        guard !groupPrefixes.contains(where: withoutTeam.hasPrefix),
            withoutTeam.wholeMatch(of: #/[A-Za-z0-9-]+(\.[A-Za-z0-9_-]+){2,}/#) != nil,
            !withoutTeam.lowercased().hasPrefix(applePrefix)
        else { return nil }

        return withoutTeam
    }

    static func organization(_ identifier: String) -> String {
        let parts = identifier.lowercased().split(separator: ".").map(String.init)

        return parts.count > 1 && parts[0].count <= shortPrefix ? parts[1] : parts[0]
    }

    static func words(_ name: String) -> [String] {
        name.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }
}
