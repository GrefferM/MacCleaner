import Foundation

public struct SimctlDevice: Decodable, Sendable {
    private struct List: Decodable {
        let devices: [String: [SimctlDevice]]
    }

    public let udid: UUID
    public let state: String
    public let isAvailable: Bool?

    public var isShutdown: Bool { state == "Shutdown" }

    public static func parse(_ output: Data) throws -> [String: [SimctlDevice]] {
        try JSONDecoder().decode(List.self, from: output).devices
    }
}
