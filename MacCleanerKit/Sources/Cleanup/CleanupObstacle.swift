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
    case remoteTool
    case simulatorRunning
    case runtimeRemains
    case packageRemains
    case serviceRemains
    case appRemains
    case toolMissing
    case toolTimedOut
    case tool(String)
    case system(String)
}
