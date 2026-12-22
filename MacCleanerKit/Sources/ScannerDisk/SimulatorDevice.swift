import Core
import Foundation

struct SimulatorDevice: Sendable {
    let url: URL
    let name: String
    let runtime: String

    var system: String { SimulatorDevices.system(runtime) }
}
