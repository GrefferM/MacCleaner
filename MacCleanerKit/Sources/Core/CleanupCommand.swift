import Foundation

public enum CleanupCommand: Hashable, Codable, Sendable {
    case dockerBuildCache
    case dockerImages
    case dockerContainers
    case dockerVolume(DockerVolumeName)
    case simulatorContents(UUID)
    case simulatorDevice(UUID)
    case simulatorRuntime([UUID])
    case brewFormula(ToolPackage, prefix: URL, isMultiVersion: Bool)
    case brewCask(ToolPackage, prefix: URL)
    case npmPackage(ToolPackage, prefix: URL)
    case pipPackage(ToolPackage, pythons: [URL], isUser: Bool)
    case uvTool(ToolPackage)
    case uvPython(ToolPackage)

    package var executables: [String] {
        switch self {
        case .dockerBuildCache, .dockerImages, .dockerContainers, .dockerVolume: ToolPaths.docker
        case .simulatorContents, .simulatorDevice, .simulatorRuntime: ToolPaths.xcrun
        case let .brewFormula(_, prefix, _), let .brewCask(_, prefix): [Self.path(prefix, "bin/brew")]
        case let .npmPackage(_, prefix): [Self.path(prefix, "bin/npm")]
        case let .pipPackage(_, pythons, _): pythons.map { $0.path(percentEncoded: false) }
        case .uvTool, .uvPython: ToolPaths.uvTool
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
        case let .brewFormula(package, _, isMultiVersion):
            [["uninstall", "--formula"] + (isMultiVersion ? ["--force"] : []) + [package.name]]
        case let .brewCask(package, _): [["uninstall", "--cask", package.name]]
        case let .npmPackage(package, prefix):
            [["uninstall", "--global", "--prefix", Self.path(prefix, ""), package.name]]
        case let .pipPackage(package, _, isUser):
            [(isUser ? [] : ["-s"]) + ["-m", "pip", "uninstall", "--yes", package.name]]
        case let .uvTool(package): [["tool", "uninstall", package.name]]
        case let .uvPython(package): [["python", "uninstall", package.name]]
        }
    }

    public var package: ToolPackage? {
        switch self {
        case let .brewFormula(package, _, _), let .brewCask(package, _), let .npmPackage(package, _),
            let .pipPackage(package, _, _), let .uvTool(package), let .uvPython(package):
            package
        case .dockerBuildCache, .dockerImages, .dockerContainers, .dockerVolume, .simulatorContents,
            .simulatorDevice, .simulatorRuntime:
            nil
        }
    }

    public var commandLine: String {
        let tool = executables.first?.split(separator: "/").last.map(String.init) ?? ""

        return steps.map { ([tool] + $0).joined(separator: " ") }.joined(separator: " && ")
    }

    public var isEstimate: Bool {
        switch self {
        case .dockerBuildCache, .dockerImages, .dockerContainers: true
        default: false
        }
    }

    package func isInstalled(_ files: any FileReading) -> Bool {
        executables.contains { files.exists(URL(filePath: $0)) }
    }

    private static func path(_ prefix: URL, _ relative: String) -> String {
        let path = relative.isEmpty ? prefix : prefix.appending(path: relative)

        return path.standardizedFileURL.path(percentEncoded: false)
    }
}
