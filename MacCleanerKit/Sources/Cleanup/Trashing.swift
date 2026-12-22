import Foundation

public protocol Trashing: Sendable {
    func trash(_ url: URL) throws -> URL?
    func restore(_ trashed: URL, to original: URL) throws
}
