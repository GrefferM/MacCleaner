import Core
import Foundation

extension CleanupCommand {
    func measured(home: URL) -> URL? {
        switch self {
        case .dockerBuildCache, .dockerImages, .dockerContainers, .dockerVolume: DockerDisk.url(home: home)
        case let .simulatorContents(id), let .simulatorDevice(id):
            SimulatorFolder.devices(home: home).appending(path: id.uuidString)
        case .simulatorRuntime, .brewFormula, .brewCask, .npmPackage, .pipPackage, .uvTool, .uvPython: nil
        }
    }
}
