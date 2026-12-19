public struct DockerUsage: Sendable, Equatable {
    public enum Kind: String, Sendable, CaseIterable {
        case images = "Images"
        case containers = "Containers"
        case volumes = "Local Volumes"
        case buildCache = "Build Cache"
    }

    public let kind: Kind
    public let size: Int64
    public let reclaimable: Int64
    public let total: Int
    public let active: Int
}
