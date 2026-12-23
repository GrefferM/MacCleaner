import AppKit
import Core

struct WorkspaceApps: RunningApps {
    private static let attempts = 20
    private static let pause = Duration.milliseconds(250)

    func names(of owner: Owner?) -> [String] {
        guard case let .apps(apps) = owner else { return [] }

        let running = Set(NSWorkspace.shared.runningApplications.compactMap { $0.bundleIdentifier?.lowercased() })

        return apps.filter { running.contains($0.bundleID.lowercased()) }.map(\.name)
    }

    func quit(_ bundleID: String) async -> Bool {
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)

        apps.forEach { $0.terminate() }

        for _ in 0..<Self.attempts {
            if apps.allSatisfy(\.isTerminated) { return true }

            try? await Task.sleep(for: Self.pause)
        }

        return false
    }
}
