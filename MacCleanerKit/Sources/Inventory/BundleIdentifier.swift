import Foundation

public enum BundleIdentifier {
    private static let applePrefix = "com.apple."
    private static let groupPrefixes = ["group.", "groups.", "systemgroup."]
    private static let shortPrefix = 3

    public static func normalized(_ name: String) -> String? {
        let withoutTeam = name.replacing(#/^[A-Z0-9]{10}\./#, with: "")

        guard !groupPrefixes.contains(where: withoutTeam.hasPrefix),
            withoutTeam.wholeMatch(of: #/[A-Za-z0-9-]+(\.[A-Za-z0-9_-]+){2,}/#) != nil,
            !withoutTeam.lowercased().hasPrefix(applePrefix)
        else { return nil }

        return withoutTeam
    }

    public static func organization(_ identifier: String) -> String {
        let parts = identifier.lowercased().split(separator: ".").map(String.init)

        guard let first = parts.first else { return "" }

        return parts.count > 1 && first.count <= shortPrefix ? parts[1] : first
    }

    public static func words(_ name: String) -> [String] {
        name.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }
}
