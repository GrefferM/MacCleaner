import Foundation

public struct RunningApp: Hashable, Sendable {
    public let pid: Int
    public let name: String
    public let bundleID: String
    public let isRegular: Bool

    public init(pid: Int, name: String, bundleID: String, isRegular: Bool) {
        self.pid = pid
        self.name = name
        self.bundleID = bundleID
        self.isRegular = isRegular
    }
}

public protocol RunningAppLookup: Sendable {
    func apps() async -> [RunningApp]
}
