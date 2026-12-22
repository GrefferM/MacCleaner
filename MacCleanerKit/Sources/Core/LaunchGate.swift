import Foundation
import Synchronization

final class LaunchGate: Sendable {
    private enum State {
        case waiting
        case launched
        case cancelled
    }

    private let state = Mutex(State.waiting)

    func launch(_ process: Process) throws {
        try state.withLock { state in
            guard state == .waiting else { throw CancellationError() }

            try process.run()

            state = .launched
        }
    }

    func cancel(_ process: Process) {
        state.withLock { state in
            if state == .launched {
                process.terminate()
            }

            state = .cancelled
        }
    }
}
