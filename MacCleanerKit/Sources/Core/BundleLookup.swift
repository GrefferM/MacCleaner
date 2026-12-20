import Foundation

public protocol BundleLookup: Sendable {
    func hasApp(bundleID: String) -> Bool
}
