import Cleanup

extension CleanupEntry {
    var isRestored: Bool {
        if case .restored = state { true } else { false }
    }
}
