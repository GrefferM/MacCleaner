import CoreServices
import Foundation

public struct LaunchServicesLookup: BundleLookup {
    public init() {}

    public func hasApp(bundleID: String) -> Bool {
        let urls = LSCopyApplicationURLsForBundleIdentifier(bundleID as CFString, nil)?.takeRetainedValue()

        return (urls as? [URL])?.isEmpty == false
    }
}
