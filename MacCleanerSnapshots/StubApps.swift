import Core
@testable import MacCleaner

struct StubApps: RunningApps {
    var running: Set<String> = []

    func quit(_ bundleID: String) async -> Bool { true }

    func names(of owner: Owner?) -> [String] {
        guard case let .apps(apps) = owner else { return [] }

        return apps.map(\.name).filter(running.contains)
    }
}
