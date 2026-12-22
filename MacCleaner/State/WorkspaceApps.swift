import AppKit
import Core

struct WorkspaceApps: RunningApps {
    func names(of owner: Owner?) -> [String] {
        guard case let .apps(apps) = owner else { return [] }

        let running = Set(NSWorkspace.shared.runningApplications.compactMap { $0.bundleIdentifier?.lowercased() })

        return apps.filter { running.contains($0.bundleID.lowercased()) }.map(\.name)
    }
}
