import Core
import Foundation

struct LaunchPlist: Sendable {
    enum Scope: Sendable {
        case userAgent
        case globalAgent
        case daemon
    }

    let url: URL
    let scope: Scope
    let label: String?
    let program: String?
    let bundleIDs: [String]
    let runsAtLoad: Bool
    let keepsAlive: Bool
    let isScheduled: Bool

    var isReadable: Bool { label != nil }
    var name: String { label ?? url.deletingPathExtension().lastPathComponent }

    static func read(_ url: URL, scope: Scope, files: any FileReading) -> LaunchPlist {
        let info = (try? files.data(at: url))
            .flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) as? [String: Any] }

        return LaunchPlist(
            url: url,
            scope: scope,
            label: info?["Label"] as? String,
            program: info?["Program"] as? String ?? (info?["ProgramArguments"] as? [String])?.first,
            bundleIDs: info?["AssociatedBundleIdentifiers"] as? [String] ?? [],
            runsAtLoad: info?["RunAtLoad"] as? Bool ?? false,
            keepsAlive: info?["KeepAlive"] as? Bool ?? (info?["KeepAlive"] is [String: Any]),
            isScheduled: info?["StartInterval"] != nil || info?["StartCalendarInterval"] != nil
        )
    }
}
