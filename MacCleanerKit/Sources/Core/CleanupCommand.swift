import Foundation

public enum CleanupCommand: Hashable, Sendable {
    case dockerBuildCache
    case dockerImages
    case dockerContainers
    case dockerVolume(DockerVolumeName)
    case simulatorContents(UUID)
    case simulatorDevice(UUID)
    case simulatorRuntime([UUID])

    package var executables: [String] {
        switch self {
        case .dockerBuildCache, .dockerImages, .dockerContainers, .dockerVolume: ToolPaths.docker
        case .simulatorContents, .simulatorDevice, .simulatorRuntime: ToolPaths.xcrun
        }
    }

    package var steps: [[String]] {
        switch self {
        case .dockerBuildCache: [["builder", "prune", "--all", "--force"]]
        case .dockerImages: [["image", "prune", "--all", "--force"]]
        case .dockerContainers: [["container", "prune", "--force"]]
        case let .dockerVolume(name): [["volume", "rm", name.value]]
        case let .simulatorContents(id): [["simctl", "erase", id.uuidString]]
        case let .simulatorDevice(id): [["simctl", "delete", id.uuidString]]
        case let .simulatorRuntime(ids): ids.map { ["simctl", "runtime", "delete", $0.uuidString] }
        }
    }

    public var commandLine: String {
        let tool = executables[0].split(separator: "/").last.map(String.init) ?? ""

        return steps.map { ([tool] + $0).joined(separator: " ") }.joined(separator: " && ")
    }

    public var isEstimate: Bool {
        switch self {
        case .dockerBuildCache, .dockerImages, .dockerContainers: true
        case .dockerVolume, .simulatorContents, .simulatorDevice, .simulatorRuntime: false
        }
    }
}
