import Core
import Foundation

extension CacheOwner {
    var kind: Owner {
        switch self {
        case .macOS, .system: .macOS
        case let .apps(apps, _): .apps(apps.map { Owner.App(name: $0.name, bundleID: $0.bundleID) })
        case let .tool(name, _, _), let .reported(name, _): .tool(name)
        case let .missingApp(id): .missingApp(id)
        case .unknown: .unknown
        }
    }

    var flags: Set<Flag> {
        guard case .missingApp = self else { return [] }

        return [.ownerMissing]
    }

    var proposal: SafetyProposal {
        switch self {
        case .apps: SafetyProposal(.review, because: .cacheAppSafety)
        case .tool(_, _, .exact): SafetyProposal(.safe, because: .cacheToolSafety)
        case .reported: SafetyProposal(.safe, because: .cacheReportedSafety)
        case .tool(_, _, .similar): SafetyProposal(.review, because: .cacheToolSimilarSafety)
        case .tool(_, _, .system): SafetyProposal(.review, because: .cacheSystemToolSafety)
        case .macOS, .system: SafetyProposal(.protected, because: .cacheMacosSafety)
        case .missingApp: SafetyProposal(.review, because: .cacheLeftoverSafety)
        case .unknown: SafetyProposal(.review, because: .cacheUnknownSafety)
        }
    }

    var name: String {
        switch self {
        case let .apps(apps, _): apps.map(\.name).joined(separator: ", ")
        case let .tool(name, _, .system): String(localized: .cacheOwnerSystemTool(name: name))
        case let .tool(name, _, _), let .reported(name, _): String(localized: .cacheOwnerTool(name: name))
        case .macOS, .system: String(localized: .cacheOwnerMacos)
        case let .missingApp(id): String(localized: .cacheOwnerMissing(id: id))
        case .unknown: String(localized: .cacheOwnerUnknown)
        }
    }

    var match: String {
        switch self {
        case let .apps(apps, match): Self.appMatch(apps, match)
        case let .tool(name, location, match): Self.toolMatch(name, location: location, match: match)
        case let .macOS(_, path): String(localized: .cacheMatchMacos(path: path))
        case let .reported(_, command): String(localized: .cacheMatchReported(command: command))
        case .missingApp: String(localized: .cacheMatchMissingApp)
        case .unknown: String(localized: .cacheMatchUnknown)
        case .system: String(localized: .cacheMatchAppleId)
        }
    }

    func reclaimable(of size: Int64) -> Int64 {
        switch self {
        case .macOS, .system: 0
        default: size
        }
    }

    func summary(title: String) -> LocalizedStringResource {
        switch self {
        case .apps: .cacheAppSummary(name: title)
        case .tool: .cacheToolSummary(name: title)
        case let .reported(tool, _): .cacheToolSummary(name: tool)
        case .macOS, .system: .cacheMacosSummary(name: title)
        case .missingApp: .cacheLeftoverSummary(id: title)
        case .unknown: .cacheUnknownSummary(name: title)
        }
    }

    private static func appMatch(_ apps: [InstalledApp], _ match: AppMatch) -> String {
        let ids = apps.map(\.bundleID).joined(separator: ", ")

        return switch match {
        case .bundleID: String(localized: .cacheMatchBundleId(id: ids))
        case .name: String(localized: .cacheMatchAppName)
        case .vendor: String(localized: .cacheMatchVendor(id: ids))
        }
    }

    private static func toolMatch(_ name: String, location: String, match: ToolMatch) -> String {
        switch match {
        case .exact: String(localized: .cacheMatchTool(location: location))
        case .similar: String(localized: .cacheMatchToolSimilar(name: name, location: location))
        case .system: String(localized: .cacheMatchSystemTool(location: location))
        }
    }
}
