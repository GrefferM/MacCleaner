public enum CleanupCommand: Hashable, Sendable {
    case dockerBuildCache
    case dockerImages
    case dockerContainers
    case dockerVolume(DockerVolumeName)

    package var executables: [String] { ToolPaths.docker }

    package var arguments: [String] {
        switch self {
        case .dockerBuildCache: ["builder", "prune", "--all", "--force"]
        case .dockerImages: ["image", "prune", "--all", "--force"]
        case .dockerContainers: ["container", "prune", "--force"]
        case let .dockerVolume(name): ["volume", "rm", name.value]
        }
    }

    public var commandLine: String { (["docker"] + arguments).joined(separator: " ") }
}
