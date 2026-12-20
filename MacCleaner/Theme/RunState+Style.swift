import Core
import SwiftUI

extension RunState {
    var title: LocalizedStringResource {
        switch self {
        case .running: .stateRunning
        case .loaded: .stateLoaded
        case .enabled: .stateEnabled
        case .disabled: .stateDisabled
        case .notLoaded: .stateNotLoaded
        }
    }

    var isRunning: Bool {
        guard case .running = self else { return false }

        return true
    }
}
