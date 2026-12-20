import Core
import Foundation

public struct ShellTrace: Sendable {
    public let path: URL
    public let file: URL
    public let line: Int
}
