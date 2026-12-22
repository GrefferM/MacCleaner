import Foundation

public struct ToolPackage: Hashable, Sendable {
    public let name: String
    public let folder: URL

    public init?(name: String, folder: URL) {
        let pattern = #/(@[A-Za-z0-9~_][A-Za-z0-9~_.-]*\/)?[A-Za-z0-9~_][A-Za-z0-9._+@~-]*/#

        guard name.wholeMatch(of: pattern) != nil else { return nil }

        self.name = name
        self.folder = folder
    }
}
