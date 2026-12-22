public enum CleanupObstacle: Error, Hashable, Codable, Sendable {
    case unsupported
    case protected
    case noPath
    case outsideHome
    case sharedFolder
    case behindLink
    case missing
    case changed
    case occupied
    case notInTrash
    case system(String)
}
