import Core

struct ServiceActions {
    var busy: Finding.ID?
    var failures: [Finding.ID: String] = [:]
    var toggle: (Finding) -> Void = { _ in }
    var copy: (String) -> Void = { _ in }
    var openLoginItems: () -> Void = {}
}
