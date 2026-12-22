import Cleanup
import Core
import Synchronization

final class StubServices: ServiceSwitching {
    private let labels = Mutex<Set<String>>([])
    private let failure: CleanupObstacle?

    init(failure: CleanupObstacle? = nil) {
        self.failure = failure
    }

    func disable(_ service: LaunchService) async throws {
        if let failure { throw failure }

        labels.withLock { _ = $0.insert(service.label) }
    }

    func enable(_ service: LaunchService) async throws {
        if let failure { throw failure }

        labels.withLock { _ = $0.remove(service.label) }
    }

    func disabledLabels() async throws -> Set<String> { labels.withLock(\.self) }
}
