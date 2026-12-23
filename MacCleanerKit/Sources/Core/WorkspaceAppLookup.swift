import AppKit

public struct WorkspaceAppLookup: RunningAppLookup {
    public init() {}

    @MainActor
    public func apps() -> [RunningApp] {
        NSWorkspace.shared.runningApplications.compactMap { app in
            guard let bundleID = app.bundleIdentifier, let name = app.localizedName else { return nil }

            return RunningApp(
                pid: Int(app.processIdentifier),
                name: name,
                bundleID: bundleID,
                isRegular: app.activationPolicy == .regular
            )
        }
    }
}
