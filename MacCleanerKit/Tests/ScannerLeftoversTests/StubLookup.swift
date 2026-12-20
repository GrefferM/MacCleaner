import Core

struct StubLookup: BundleLookup {
    let installed: Set<String>

    func hasApp(bundleID: String) -> Bool { installed.contains(bundleID) }
}
