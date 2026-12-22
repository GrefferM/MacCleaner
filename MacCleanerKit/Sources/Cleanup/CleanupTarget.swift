import Core
import Foundation

public enum CleanupTarget: Hashable, Sendable {
    case file(URL, FileIdentity)
    case command(CleanupCommand)
}
